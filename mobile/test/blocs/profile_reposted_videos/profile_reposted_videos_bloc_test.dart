// ABOUTME: Tests for ProfileRepostedVideosBloc - syncing and fetching reposted
// ABOUTME: videos. Tests syncing from repository, loading from cache, and state
// ABOUTME: management.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:cache_sync/cache_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_reposted_videos/profile_reposted_videos_bloc.dart';
import 'package:openvine/blocs/profile_shared/profile_tab_page_size.dart';
import 'package:openvine/blocs/profile_shared/profile_video_list_snapshot.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:videos_repository/videos_repository.dart';

/// A window the user scrolled two pages deep into before leaving the tab.
const int _scrolledWindow = ProfileTabPagination.pageSize * 2;

class _MockRepostsRepository extends Mock implements RepostsRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

/// In-memory [CacheDao] so the bloc's [CacheSync] reads/writes are isolated
/// per test without touching disk.
class _InMemoryCacheDao implements CacheDao {
  final Map<String, String> _store = {};

  /// Keys whose entries read as expired, as a past-TTL row would.
  final Set<String> staleKeys = {};

  /// When set, [write] parks until it completes, holding a sync handler in the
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

void main() {
  group('ProfileRepostedVideosBloc', () {
    late _MockRepostsRepository mockRepostsRepository;
    late _MockVideosRepository mockVideosRepository;
    late _InMemoryCacheDao cacheDao;
    late StreamController<Set<String>> repostedIdsController;

    // 64-character hex pubkeys for testing
    const currentUserPubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const otherUserPubkey =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

    setUp(() async {
      mockRepostsRepository = _MockRepostsRepository();
      mockVideosRepository = _MockVideosRepository();
      cacheDao = _InMemoryCacheDao();
      await CacheSync.init(dao: cacheDao);
      repostedIdsController = StreamController<Set<String>>.broadcast();

      // Default stub for watchRepostedAddressableIds
      when(() => mockRepostsRepository.watchRepostedAddressableIds())
          .thenAnswer((_) => repostedIdsController.stream);

      // Default stub for getOrderedRepostedAddressableIds (returns empty = no cache)
      // This forces the "no cache" flow which syncs from relay
      when(() => mockRepostsRepository.getOrderedRepostedAddressableIds())
          .thenAnswer((_) async => []);
    });

    tearDown(() async {
      await repostedIdsController.close();
    });

    ProfileRepostedVideosBloc createBloc({
      String? targetUserPubkey,
      Stream<String>? removedVideoIds,
      bool Function(VideoEvent video)? deletedVideoFilter,
    }) => ProfileRepostedVideosBloc(
      repostsRepository: mockRepostsRepository,
      videosRepository: mockVideosRepository,
      currentUserPubkey: currentUserPubkey,
      targetUserPubkey: targetUserPubkey,
      removedVideoIds: removedVideoIds ?? const Stream<String>.empty(),
      deletedVideoFilter: deletedVideoFilter ?? (_) => false,
    );

    VideoEvent createTestVideo({
      required String id,
      required String pubkey,
      required String vineId,
      int? eventKind,
    }) {
      final now = DateTime.now();
      return VideoEvent(
        id: id,
        pubkey: pubkey,
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        content: '',
        timestamp: now,
        title: 'Test Video $id',
        videoUrl: 'https://example.com/video.mp4',
        thumbnailUrl: 'https://example.com/thumb.jpg',
        vineId: vineId,
        addressableDTag: vineId,
        eventKind: eventKind,
      );
    }

    /// Creates an addressable ID in the format: 34236:pubkey:d-tag
    String createAddressableId(String pubkey, String dTag) {
      return '34236:$pubkey:$dTag';
    }

    test('initial state is initial with empty collections', () async {
      final bloc = createBloc();
      expect(bloc.state.status, ProfileRepostedVideosStatus.initial);
      expect(bloc.state.videos, isEmpty);
      expect(bloc.state.repostedAddressableIds, isEmpty);
      expect(bloc.state.error, isNull);
      await bloc.close();
    });

    group('ProfileRepostedVideosState', () {
      test('isLoaded returns true when status is success', () {
        const initialState = ProfileRepostedVideosState();
        const successState = ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
        );

        expect(initialState.isLoaded, isFalse);
        expect(successState.isLoaded, isTrue);
      });

      test('isLoading returns true when status is loading or syncing', () {
        const initialState = ProfileRepostedVideosState();
        const loadingState = ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.loading,
        );
        const syncingState = ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.syncing,
        );

        expect(initialState.isLoading, isFalse);
        expect(loadingState.isLoading, isTrue);
        expect(syncingState.isLoading, isTrue);
      });

      test('copyWith creates copy with updated values', () {
        const state = ProfileRepostedVideosState();

        final updated = state.copyWith(
          status: ProfileRepostedVideosStatus.success,
          repostedAddressableIds: ['34236:abc:123'],
        );

        expect(updated.status, ProfileRepostedVideosStatus.success);
        expect(updated.repostedAddressableIds, ['34236:abc:123']);
      });

      test('copyWith preserves values when not specified', () {
        const state = ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          repostedAddressableIds: ['34236:abc:123'],
        );

        final updated = state.copyWith();

        expect(updated.status, ProfileRepostedVideosStatus.success);
        expect(updated.repostedAddressableIds, ['34236:abc:123']);
      });

      test('copyWith clearError removes error', () {
        const state = ProfileRepostedVideosState(
          error: ProfileRepostedVideosError.loadFailed,
        );

        final updated = state.copyWith(clearError: true);

        expect(updated.error, isNull);
      });

      test('props includes all relevant fields', () {
        final state = ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          videos: [
            createTestVideo(id: 'e1', pubkey: currentUserPubkey, vineId: 'd1'),
          ],
          repostedAddressableIds: const ['34236:abc:123'],
          isLoadingMore: true,
          hasMoreContent: false,
        );

        expect(state.props, [
          ProfileRepostedVideosStatus.success,
          state.videos,
          const ['34236:abc:123'],
          null,
          true, // isLoadingMore
          false, // isRefreshing
          false, // hasMoreContent
          0, // nextPageOffset
          0, // lastFetchResolvedVideoCount
        ]);
      });

      test('copyWith updates isRefreshing', () {
        const state = ProfileRepostedVideosState();

        expect(state.isRefreshing, isFalse);
        expect(state.copyWith(isRefreshing: true).isRefreshing, isTrue);
      });
    });

    group('ProfileRepostedVideosSyncRequested', () {
      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'emits [success] with empty videos when no reposted IDs',
        setUp: () {
          when(() => mockRepostsRepository.syncUserReposts())
              .thenAnswer((_) async => const RepostsSyncResult.empty());
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            hasMoreContent: false,
          ),
        ],
      );

      test(
        're-sync of a settled empty tab still settles (pull-to-refresh)',
        () async {
          when(() => mockRepostsRepository.syncUserReposts())
              .thenAnswer((_) async => const RepostsSyncResult.empty());
          final bloc = createBloc();
          addTearDown(bloc.close);

          bloc.add(const ProfileRepostedVideosSyncRequested());
          await bloc.stream.firstWhere(
            (state) => state.status == ProfileRepostedVideosStatus.success,
          );

          // Mirrors how ProfileGridView's RefreshIndicator awaits this tab:
          // it holds the spinner until the bloc reports a settled state.
          final emitted = <ProfileRepostedVideosState>[];
          final subscription = bloc.stream.listen(emitted.add);
          addTearDown(subscription.cancel);

          bloc.add(const ProfileRepostedVideosSyncRequested());
          final settled = await bloc.stream
              .firstWhere(
                (state) =>
                    !state.isRefreshing &&
                    state.status != ProfileRepostedVideosStatus.syncing &&
                    state.status != ProfileRepostedVideosStatus.loading,
              )
              .timeout(const Duration(seconds: 1));

          expect(settled.status, ProfileRepostedVideosStatus.success);
          expect(settled.videos, isEmpty);
          // The start/end edges are what let the refresh settle — without them
          // the terminal state equals the current one and bloc suppresses it.
          expect(
            emitted.map((state) => (state.status, state.isRefreshing)),
            const [
              (ProfileRepostedVideosStatus.success, true),
              (ProfileRepostedVideosStatus.success, false),
            ],
          );
        },
      );

      test('a sync arriving during the snapshot write still runs', () async {
        when(() => mockRepostsRepository.syncUserReposts())
            .thenAnswer((_) async => const RepostsSyncResult.empty());
        final bloc = createBloc();
        addTearDown(bloc.close);

        // Park the first sync in its post-emit snapshot write — the window in
        // which the tab already looks settled but the handler is still busy.
        final writeGate = Completer<void>();
        cacheDao.writeGate = writeGate;
        final firstSync = Completer<void>();
        bloc.add(ProfileRepostedVideosSyncRequested(completer: firstSync));
        await bloc.stream.firstWhere(
          (state) => state.status == ProfileRepostedVideosStatus.success,
        );
        expect(firstSync.isCompleted, isFalse);

        // A pull landing in that window used to be discarded outright, leaving
        // the RefreshIndicator with nothing left to wait for.
        final secondSync = Completer<void>();
        bloc.add(ProfileRepostedVideosSyncRequested(completer: secondSync));
        writeGate.complete();

        await Future.wait([firstSync.future, secondSync.future]).timeout(
          const Duration(seconds: 1),
          onTimeout: () => fail(
            'a sync dispatched during the snapshot write never completed — '
            'pull-to-refresh would spin forever',
          ),
        );
      });

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'emits [success] with videos when reposts found',
        setUp: () {
          final addressableId1 = createAddressableId(currentUserPubkey, 'd1');
          final addressableId2 = createAddressableId(currentUserPubkey, 'd2');
          final video1 = createTestVideo(
            id: 'e1',
            pubkey: currentUserPubkey,
            vineId: 'd1',
          );
          final video2 = createTestVideo(
            id: 'e2',
            pubkey: currentUserPubkey,
            vineId: 'd2',
          );

          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: [addressableId1, addressableId2],
              addressableIdToRepostId: {
                addressableId1: 'repost1',
                addressableId2: 'repost2',
              },
            ),
          );
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer((_) async => [video1, video2]);
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having(
                (s) => s.status,
                'status',
                ProfileRepostedVideosStatus.success,
              )
              .having((s) => s.isRefreshing, 'isRefreshing', false)
              .having(
                (s) => s.repostedAddressableIds.length,
                'addressable IDs count',
                2,
              )
              .having((s) => s.videos.length, 'videos count', 2)
              .having((s) => s.nextPageOffset, 'nextPageOffset', 2),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'emits [failure] when sync fails and nothing is cached',
        setUp: () {
          when(() => mockRepostsRepository.syncUserReposts())
              .thenThrow(const SyncFailedException('Network error'));
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.failure,
            error: ProfileRepostedVideosError.syncFailed,
          ),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'shows a stale snapshot while revalidating',
        setUp: () async {
          const key = '$currentUserPubkey:profile_reposted_videos';
          final id1 = createAddressableId(currentUserPubkey, 'd1');
          final id2 = createAddressableId(currentUserPubkey, 'd2');
          await cacheDao.write(
            key: key,
            payload: ProfileVideoListSnapshot(
              videos: [
                createTestVideo(
                  id: 'e1',
                  pubkey: currentUserPubkey,
                  vineId: 'd1',
                ),
                createTestVideo(
                  id: 'e2',
                  pubkey: currentUserPubkey,
                  vineId: 'd2',
                ),
              ],
              itemIds: [id1, id2],
              nextPageOffset: 2,
              hasMoreContent: false,
            ).toJson(),
          );
          cacheDao.staleKeys.add(key);
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: [id1, id2],
              addressableIdToRepostId: const {},
            ),
          );
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', true)
              .having(
                (s) => s.videos.map((v) => v.id).toList(),
                'stale videos',
                ['e1', 'e2'],
              ),
          isA<ProfileRepostedVideosState>().having(
            (s) => s.isRefreshing,
            'isRefreshing',
            false,
          ),
        ],
        verify: (_) {
          verify(() => mockRepostsRepository.syncUserReposts()).called(1);
        },
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'serves cached snapshot, then only flips the bar off when unchanged',
        setUp: () async {
          final id1 = createAddressableId(currentUserPubkey, 'd1');
          final id2 = createAddressableId(currentUserPubkey, 'd2');
          await cacheDao.write(
            key: '$currentUserPubkey:profile_reposted_videos',
            payload: ProfileVideoListSnapshot(
              videos: [
                createTestVideo(
                  id: 'e1',
                  pubkey: currentUserPubkey,
                  vineId: 'd1',
                ),
                createTestVideo(
                  id: 'e2',
                  pubkey: currentUserPubkey,
                  vineId: 'd2',
                ),
              ],
              itemIds: [id1, id2],
              nextPageOffset: 2,
              hasMoreContent: false,
            ).toJson(),
          );
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: [id1, id2],
              addressableIdToRepostId: const {},
            ),
          );
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', true)
              .having((s) => s.videos.length, 'cached videos', 2),
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', false)
              .having((s) => s.videos.length, 'unchanged videos', 2),
        ],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          );
        },
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'reconcile that resolves nothing reports the reposts as unresolved',
        // #7587's archetype on the warm path: the previously-shown videos have
        // all been un-reposted, so none of them is in the reconcile window.
        // They are no evidence that the window resolved, and counting them as
        // such would send the tab back to "Nothing reposted yet".
        setUp: () async {
          final id1 = createAddressableId(currentUserPubkey, 'd1');
          final id2 = createAddressableId(currentUserPubkey, 'd2');
          await cacheDao.write(
            key: '$currentUserPubkey:profile_reposted_videos',
            payload: ProfileVideoListSnapshot(
              videos: [
                createTestVideo(
                  id: 'e1',
                  pubkey: currentUserPubkey,
                  vineId: 'd1',
                ),
              ],
              itemIds: [id1],
              nextPageOffset: 1,
              hasMoreContent: false,
            ).toJson(),
          );
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: [id2],
              addressableIdToRepostId: const {},
            ),
          );
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer((_) async => []);
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        skip: 1,
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.videos, 'videos', isEmpty)
              .having(
                (s) => s.repostedAddressableIds.length,
                'repostedAddressableIds',
                1,
              )
              .having(
                (s) => s.hasUnresolvedReposts,
                'hasUnresolvedReposts',
                true,
              ),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'filters tombstoned videos from cached snapshot restore',
        setUp: () async {
          final id1 = createAddressableId(currentUserPubkey, 'd1');
          final deletedId = createAddressableId(currentUserPubkey, 'deleted-d');
          await cacheDao.write(
            key: '$currentUserPubkey:profile_reposted_videos',
            payload: ProfileVideoListSnapshot(
              videos: [
                createTestVideo(
                  id: 'e1',
                  pubkey: currentUserPubkey,
                  vineId: 'd1',
                ),
                createTestVideo(
                  id: 'deleted-event',
                  pubkey: currentUserPubkey,
                  vineId: 'deleted-d',
                ),
              ],
              itemIds: [id1, deletedId],
              nextPageOffset: 2,
              hasMoreContent: false,
            ).toJson(),
          );
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: [id1],
              addressableIdToRepostId: const {},
            ),
          );
        },
        build: () => createBloc(
          deletedVideoFilter: (video) => video.id == 'deleted-event',
        ),
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', true)
              .having(
                (s) => s.videos.map((v) => v.id).toList(),
                'cached videos',
                ['e1'],
              ),
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', false)
              .having(
                (s) => s.videos.map((v) => v.id).toList(),
                'unchanged videos',
                ['e1'],
              ),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'removal event drops video and persists snapshot without it',
        build: () => createBloc(
          deletedVideoFilter: (video) => video.id == 'deleted-event',
        ),
        seed: () {
          final id1 = createAddressableId(currentUserPubkey, 'd1');
          final deletedId = createAddressableId(currentUserPubkey, 'deleted-d');
          return ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: [
              createTestVideo(
                id: 'e1',
                pubkey: currentUserPubkey,
                vineId: 'd1',
              ),
              createTestVideo(
                id: 'deleted-event',
                pubkey: currentUserPubkey,
                vineId: 'deleted-d',
              ),
            ],
            repostedAddressableIds: [id1, deletedId],
            nextPageOffset: 2,
            hasMoreContent: false,
          );
        },
        act: (bloc) =>
            bloc.add(const ProfileRepostedVideosVideoRemoved('deleted-event')),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.videos.map((v) => v.id).toList(), 'videos', [
                'e1',
              ])
              .having(
                (s) => s.repostedAddressableIds,
                'repostedAddressableIds',
                [createAddressableId(currentUserPubkey, 'd1')],
              )
              .having((s) => s.nextPageOffset, 'nextPageOffset', 1),
        ],
        verify: (_) async {
          final cached = await CacheSync.read<ProfileVideoListSnapshot>(
            key: '$currentUserPubkey:profile_reposted_videos',
            fromJson: ProfileVideoListSnapshot.fromJson,
          );
          expect(cached, isNotNull);
          expect(cached!.videos.map((v) => v.id), ['e1']);
          expect(cached.itemIds, [
            createAddressableId(currentUserPubkey, 'd1'),
          ]);
        },
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'removal shifts nextPageOffset left when deleting before the cursor',
        build: () => createBloc(
          deletedVideoFilter: (video) => video.id == 'deleted-event',
        ),
        seed: () {
          final id1 = createAddressableId(currentUserPubkey, 'd1');
          final deletedId = createAddressableId(currentUserPubkey, 'deleted-d');
          final id2 = createAddressableId(currentUserPubkey, 'd2');
          return ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: [
              createTestVideo(
                id: 'e1',
                pubkey: currentUserPubkey,
                vineId: 'd1',
              ),
              createTestVideo(
                id: 'deleted-event',
                pubkey: currentUserPubkey,
                vineId: 'deleted-d',
              ),
            ],
            repostedAddressableIds: [id1, deletedId, id2],
            nextPageOffset: 2,
          );
        },
        act: (bloc) =>
            bloc.add(const ProfileRepostedVideosVideoRemoved('deleted-event')),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.videos.map((v) => v.id).toList(), 'videos', [
                'e1',
              ])
              .having(
                (s) => s.repostedAddressableIds,
                'repostedAddressableIds',
                [
                  createAddressableId(currentUserPubkey, 'd1'),
                  createAddressableId(currentUserPubkey, 'd2'),
                ],
              )
              .having((s) => s.nextPageOffset, 'nextPageOffset', 1),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'grows a persisted window shorter than a page even when the reposted '
        'ID list is unchanged',
        setUp: () async {
          final ids = List.generate(
            ProfileTabPagination.pageSize + 14,
            (i) => createAddressableId(currentUserPubkey, 'd$i'),
          );
          await cacheDao.write(
            key: '$currentUserPubkey:profile_reposted_videos',
            payload: ProfileVideoListSnapshot(
              videos: List.generate(
                6,
                (i) => createTestVideo(
                  id: 'e$i',
                  pubkey: currentUserPubkey,
                  vineId: 'd$i',
                ),
              ),
              itemIds: ids,
              nextPageOffset: 6,
              hasMoreContent: true,
            ).toJson(),
          );
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: ids,
              addressableIdToRepostId: const {},
            ),
          );
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer((invocation) async {
            final requested = invocation.positionalArguments[0] as List<String>;
            return [
              for (final id in requested)
                createTestVideo(
                  id: 'e${id.split(':').last.substring(1)}',
                  pubkey: currentUserPubkey,
                  vineId: id.split(':').last,
                ),
            ];
          });
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>().having(
            (s) => s.videos.length,
            'short cached window served first',
            6,
          ),
          isA<ProfileRepostedVideosState>()
              .having(
                (s) => s.videos.length,
                'grown to a full page',
                ProfileTabPagination.pageSize,
              )
              .having(
                (s) => s.nextPageOffset,
                'nextPageOffset',
                ProfileTabPagination.pageSize,
              )
              .having((s) => s.hasMoreContent, 'hasMoreContent', true),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'stays on the fast path for a sub-page window whose IDs are all '
        'consumed',
        setUp: () async {
          // 6 addressable IDs consumed, only 5 resolved to a video. The
          // window is under a page with nothing left to top it up with, so
          // revalidation must not re-enter reconcile. See
          // ProfileLikedVideosBloc's sibling test for the loop this pins.
          final ids = List.generate(
            6,
            (i) => createAddressableId(currentUserPubkey, 'd$i'),
          );
          await cacheDao.write(
            key: '$currentUserPubkey:profile_reposted_videos',
            payload: ProfileVideoListSnapshot(
              videos: [
                for (var i = 0; i < 6; i++)
                  if (i != 3)
                    createTestVideo(
                      id: 'e$i',
                      pubkey: currentUserPubkey,
                      vineId: 'd$i',
                    ),
              ],
              itemIds: ids,
              nextPageOffset: 6,
              hasMoreContent: false,
            ).toJson(),
          );
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: ids,
              addressableIdToRepostId: const {},
            ),
          );
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer((invocation) async {
            final requested = invocation.positionalArguments[0] as List<String>;
            return [
              for (final id in requested)
                if (id.split(':').last != 'd3')
                  createTestVideo(
                    id: 'e${id.split(':').last.substring(1)}',
                    pubkey: currentUserPubkey,
                    vineId: id.split(':').last,
                  ),
            ];
          });
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.videos.length, 'cached videos', 5)
              .having((s) => s.isRefreshing, 'isRefreshing', true),
          isA<ProfileRepostedVideosState>()
              .having((s) => s.videos.length, 'unchanged videos', 5)
              .having((s) => s.nextPageOffset, 'nextPageOffset', 6)
              .having((s) => s.isRefreshing, 'isRefreshing', false),
        ],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          );
        },
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'reopen restores the full scrolled-through list from cache',
        setUp: () async {
          final ids = List.generate(
            _scrolledWindow + 4,
            (i) => createAddressableId(currentUserPubkey, 'd$i'),
          );
          // Two pages deep, so restoring page 1 would be visibly wrong.
          final videos = List.generate(
            _scrolledWindow,
            (i) => createTestVideo(
              id: 'e$i',
              pubkey: currentUserPubkey,
              vineId: 'd$i',
            ),
          );
          await cacheDao.write(
            key: '$otherUserPubkey:profile_reposted_videos',
            payload: ProfileVideoListSnapshot(
              videos: videos,
              itemIds: ids,
              nextPageOffset: _scrolledWindow,
              hasMoreContent: true,
            ).toJson(),
          );
          when(() => mockRepostsRepository.fetchUserReposts(any()))
              .thenAnswer((_) async => ids);
        },
        build: () => createBloc(targetUserPubkey: otherUserPubkey),
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 100),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', true)
              .having((s) => s.videos.length, 'cached videos', _scrolledWindow)
              .having(
                (s) => s.nextPageOffset,
                'nextPageOffset',
                _scrolledWindow,
              ),
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', false)
              .having(
                (s) => s.videos.length,
                'revalidated videos',
                _scrolledWindow,
              ),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'preserves order of reposted addressable IDs in result',
        setUp: () {
          final addressableId1 = createAddressableId(currentUserPubkey, 'd1');
          final addressableId2 = createAddressableId(currentUserPubkey, 'd2');
          final addressableId3 = createAddressableId(currentUserPubkey, 'd3');
          final video1 = createTestVideo(
            id: 'e1',
            pubkey: currentUserPubkey,
            vineId: 'd1',
          );
          final video2 = createTestVideo(
            id: 'e2',
            pubkey: currentUserPubkey,
            vineId: 'd2',
          );
          final video3 = createTestVideo(
            id: 'e3',
            pubkey: currentUserPubkey,
            vineId: 'd3',
          );

          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: [
                addressableId3,
                addressableId1,
                addressableId2,
              ],
              addressableIdToRepostId: const {},
            ),
          );
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer((_) async => [video3, video1, video2]);
        },
        build: createBloc,
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having(
                (s) => s.status,
                'status',
                ProfileRepostedVideosStatus.success,
              )
              .having(
                (s) => s.videos.map((v) => v.vineId).toList(),
                'video vineIds order',
                ['d3', 'd1', 'd2'],
              ),
        ],
      );
    });

    group('a Kind 34235 video reposted under the old 34236 key (#10776)', () {
      // Divine stored this repost under 34236:, but the video's own
      // coordinate is 34235:.
      final legacyId = createAddressableId(currentUserPubkey, 'normal');
      final otherId = createAddressableId(currentUserPubkey, 'd2');

      VideoEvent normalVideo() => createTestVideo(
        id: 'normal-event',
        pubkey: currentUserPubkey,
        vineId: 'normal',
        eventKind: 34235,
      );
      VideoEvent otherVideo() =>
          createTestVideo(id: 'e2', pubkey: currentUserPubkey, vineId: 'd2');

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'keeps it when a refresh reconciles the list',
        setUp: () {
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: [otherId, legacyId],
              addressableIdToRepostId: const {},
            ),
          );
          final byId = {otherId: otherVideo(), legacyId: normalVideo()};
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer(
            (invocation) async => [
              for (final id
                  in invocation.positionalArguments.first as List<String>)
                ?byId[id],
            ],
          );
        },
        build: createBloc,
        seed: () => ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          videos: [normalVideo()],
          repostedAddressableIds: [legacyId],
          nextPageOffset: 1,
          hasMoreContent: false,
        ),
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>().having(
            (s) => s.isRefreshing,
            'isRefreshing',
            true,
          ),
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isRefreshing, 'isRefreshing', false)
              .having((s) => s.videos.map((v) => v.id).toList(), 'videos', [
                'e2',
                'normal-event',
              ]),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'drops its old key when it is removed',
        build: () => createBloc(
          deletedVideoFilter: (video) => video.id == 'normal-event',
        ),
        seed: () => ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          videos: [normalVideo(), otherVideo()],
          repostedAddressableIds: [legacyId, otherId],
          nextPageOffset: 2,
          hasMoreContent: false,
        ),
        act: (bloc) =>
            bloc.add(const ProfileRepostedVideosVideoRemoved('normal-event')),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having((s) => s.videos.map((v) => v.id).toList(), 'videos', [
                'e2',
              ])
              .having(
                (s) => s.repostedAddressableIds,
                'repostedAddressableIds',
                [otherId],
              ),
        ],
      );

      group('beside a real Kind 34236 video under the same d', () {
        const ownId = '34235:$currentUserPubkey:normal';
        VideoEvent verticalVideo() => createTestVideo(
          id: 'vertical-event',
          pubkey: currentUserPubkey,
          vineId: 'normal',
          eventKind: 34236,
        );

        blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
          'leaves the 34236 key to the real one on refresh',
          setUp: () {
            when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
              (_) async => RepostsSyncResult(
                orderedAddressableIds: [otherId, legacyId, ownId],
                addressableIdToRepostId: const {},
              ),
            );
            when(
              () => mockVideosRepository.getVideosByAddressableIds(
                any(),
                cacheResults: any(named: 'cacheResults'),
              ),
            ).thenAnswer((_) async => [otherVideo()]);
          },
          build: createBloc,
          seed: () => ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: [verticalVideo(), normalVideo()],
            repostedAddressableIds: [legacyId, ownId],
            nextPageOffset: 2,
            hasMoreContent: false,
          ),
          act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
          wait: const Duration(milliseconds: 50),
          skip: 1,
          expect: () => [
            isA<ProfileRepostedVideosState>().having(
              (s) => s.videos.map((v) => v.id).toList(),
              'videos',
              ['e2', 'vertical-event', 'normal-event'],
            ),
          ],
        );

        blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
          'keeps the 34236 key while the real one stays',
          build: () => createBloc(
            deletedVideoFilter: (video) => video.id == 'normal-event',
          ),
          seed: () => ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            videos: [verticalVideo(), normalVideo()],
            repostedAddressableIds: [legacyId, ownId],
            nextPageOffset: 2,
            hasMoreContent: false,
          ),
          act: (bloc) =>
              bloc.add(const ProfileRepostedVideosVideoRemoved('normal-event')),
          wait: const Duration(milliseconds: 50),
          expect: () => [
            isA<ProfileRepostedVideosState>().having(
              (s) => s.repostedAddressableIds,
              'repostedAddressableIds',
              [legacyId],
            ),
          ],
        );
      });

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'drops its old key when a cached snapshot holds it deleted',
        setUp: () async {
          await cacheDao.write(
            key: '$currentUserPubkey:profile_reposted_videos',
            payload: ProfileVideoListSnapshot(
              videos: [otherVideo(), normalVideo()],
              itemIds: [otherId, legacyId],
              nextPageOffset: 2,
              hasMoreContent: false,
            ).toJson(),
          );
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer(
            (_) async => RepostsSyncResult(
              orderedAddressableIds: [otherId],
              addressableIdToRepostId: const {},
            ),
          );
        },
        build: () => createBloc(
          deletedVideoFilter: (video) => video.id == 'normal-event',
        ),
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          isA<ProfileRepostedVideosState>().having(
            (s) => s.repostedAddressableIds,
            'cached repostedAddressableIds',
            [otherId],
          ),
          isA<ProfileRepostedVideosState>().having(
            (s) => s.isRefreshing,
            'isRefreshing',
            false,
          ),
        ],
      );
    });

    group('ProfileRepostedVideosSubscriptionRequested', () {
      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'removes video when unreposted via stream',
        build: createBloc,
        seed: () {
          final addressableId1 = createAddressableId(currentUserPubkey, 'd1');
          final addressableId2 = createAddressableId(currentUserPubkey, 'd2');
          return ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            repostedAddressableIds: [addressableId1, addressableId2],
            videos: [
              createTestVideo(
                id: 'e1',
                pubkey: currentUserPubkey,
                vineId: 'd1',
              ),
              createTestVideo(
                id: 'e2',
                pubkey: currentUserPubkey,
                vineId: 'd2',
              ),
            ],
          );
        },
        act: (bloc) async {
          // Start subscription first
          bloc.add(const ProfileRepostedVideosSubscriptionRequested());
          // Wait for subscription to be set up
          await pumpEventQueue();
          // Emit stream with addressableId2 removed (unreposted)
          repostedIdsController.add({
            createAddressableId(currentUserPubkey, 'd1'),
          });
        },
        wait: const Duration(milliseconds: 100),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having(
                (s) => s.repostedAddressableIds.length,
                'addressable IDs count',
                1,
              )
              .having((s) => s.videos.length, 'videos count', 1)
              .having(
                (s) => s.videos.first.vineId,
                'remaining video vineId',
                'd1',
              ),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'ignores stream changes during initial or syncing status',
        build: createBloc,
        seed: () => const ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.syncing,
        ),
        act: (bloc) async {
          bloc.add(const ProfileRepostedVideosSubscriptionRequested());
          await pumpEventQueue();
          repostedIdsController.add({
            createAddressableId(currentUserPubkey, 'd1'),
          });
        },
        wait: const Duration(milliseconds: 100),
        expect: () => <ProfileRepostedVideosState>[],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'fetches and prepends the video when a new repost arrives via stream',
        setUp: () {
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer(
            (_) async => [
              createTestVideo(
                id: 'e2',
                pubkey: currentUserPubkey,
                vineId: 'd2',
              ),
            ],
          );
        },
        build: createBloc,
        seed: () => ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          repostedAddressableIds: [
            createAddressableId(currentUserPubkey, 'd1'),
          ],
          videos: [
            createTestVideo(id: 'e1', pubkey: currentUserPubkey, vineId: 'd1'),
          ],
          nextPageOffset: 1,
        ),
        act: (bloc) async {
          bloc.add(const ProfileRepostedVideosSubscriptionRequested());
          await pumpEventQueue();
          // d2 reposted, prepended (most-recent-first).
          repostedIdsController.add({
            createAddressableId(currentUserPubkey, 'd2'),
            createAddressableId(currentUserPubkey, 'd1'),
          });
        },
        wait: const Duration(milliseconds: 100),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having(
                (s) => s.repostedAddressableIds,
                'repostedAddressableIds',
                containsAll([
                  createAddressableId(currentUserPubkey, 'd1'),
                  createAddressableId(currentUserPubkey, 'd2'),
                ]),
              )
              // The new repost is fetched and shown at the top.
              .having((s) => s.videos.map((v) => v.vineId).toList(), 'videos', [
                'd2',
                'd1',
              ]),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'syncs every repost, not just the one that arrived, when the tab '
        'shows a failed load (#11182)',
        setUp: () {
          final newest = createAddressableId(currentUserPubkey, 'd2');
          final older = createAddressableId(currentUserPubkey, 'd1');
          // The live subscription asks for one event, so it brings only the
          // newest repost back once the relay answers again.
          when(
            () => mockRepostsRepository.getOrderedRepostedAddressableIds(),
          ).thenAnswer((_) async => [newest]);
          when(() => mockRepostsRepository.syncUserReposts()).thenAnswer((
            _,
          ) async {
            repostedIdsController.add({newest, older});
            return RepostsSyncResult(
              orderedAddressableIds: [newest, older],
              addressableIdToRepostId: const {},
            );
          });
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer(
            (invocation) async => [
              for (final id
                  in invocation.positionalArguments.first as List<String>)
                createTestVideo(
                  id: 'e-${id.split(':').last}',
                  pubkey: currentUserPubkey,
                  vineId: id.split(':').last,
                ),
            ],
          );
        },
        build: createBloc,
        seed: () => const ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.failure,
        ),
        act: (bloc) async {
          bloc.add(const ProfileRepostedVideosSubscriptionRequested());
          await pumpEventQueue();
          repostedIdsController.add({
            createAddressableId(currentUserPubkey, 'd2'),
          });
        },
        wait: const Duration(milliseconds: 100),
        // Never settles on the one repost the subscription brought back, not
        // even on the way to the full list.
        expect: () => everyElement(
          isNot(
            isA<ProfileRepostedVideosState>()
                .having(
                  (s) => s.status,
                  'status',
                  ProfileRepostedVideosStatus.success,
                )
                .having((s) => s.videos.length, 'videos', 1),
          ),
        ),
        verify: (bloc) {
          expect(bloc.state.status, ProfileRepostedVideosStatus.success);
          expect(bloc.state.videos.map((v) => v.vineId), equals(['d2', 'd1']));
        },
      );
    });

    blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
      'does not queue another recovery sync from its own ID emissions',
      setUp: () {
        var syncCount = 0;
        when(() => mockRepostsRepository.syncUserReposts())
            .thenAnswer((_) async {
              // A real sync emits the local IDs before starting its relay read.
              // One such emission is enough to detect a self-triggered retry.
              if (++syncCount == 1) {
                repostedIdsController.add({
                  createAddressableId(currentUserPubkey, 'd2'),
                });
              }
              return RepostsSyncResult(
                orderedAddressableIds: [
                  createAddressableId(currentUserPubkey, 'd2'),
                ],
                addressableIdToRepostId: const {},
              );
            });
        when(
          () => mockVideosRepository.getVideosByAddressableIds(
            any(),
            cacheResults: any(named: 'cacheResults'),
          ),
        ).thenThrow(Exception('Video lookup failed'));
      },
      build: createBloc,
      seed: () => const ProfileRepostedVideosState(
        status: ProfileRepostedVideosStatus.failure,
      ),
      act: (bloc) async {
        final failed = bloc.stream.firstWhere(
          (state) =>
              state.status == ProfileRepostedVideosStatus.failure &&
              !state.isRefreshing,
        );
        bloc.add(const ProfileRepostedVideosSubscriptionRequested());
        await pumpEventQueue();
        repostedIdsController.add({
          createAddressableId(currentUserPubkey, 'd2'),
        });
        await failed;
        await pumpEventQueue();
      },
      errors: () => [isA<Exception>()],
      verify: (bloc) {
        expect(bloc.state.status, ProfileRepostedVideosStatus.failure);
        verify(() => mockRepostsRepository.syncUserReposts()).called(1);
      },
    );

    group('ProfileRepostedVideosLoadMoreRequested', () {
      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'does nothing when status is not success',
        build: createBloc,
        seed: () => const ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.loading,
        ),
        act: (bloc) => bloc.add(const ProfileRepostedVideosLoadMoreRequested()),
        expect: () => <ProfileRepostedVideosState>[],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'does nothing when already loading more',
        build: createBloc,
        seed: () => const ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          isLoadingMore: true,
        ),
        act: (bloc) => bloc.add(const ProfileRepostedVideosLoadMoreRequested()),
        expect: () => <ProfileRepostedVideosState>[],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'does nothing when no more content',
        build: createBloc,
        seed: () => const ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          hasMoreContent: false,
        ),
        act: (bloc) => bloc.add(const ProfileRepostedVideosLoadMoreRequested()),
        expect: () => <ProfileRepostedVideosState>[],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'sets hasMoreContent to false when all videos loaded',
        build: createBloc,
        seed: () => ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          videos: [
            createTestVideo(id: 'e1', pubkey: currentUserPubkey, vineId: 'd1'),
          ],
          repostedAddressableIds: [
            createAddressableId(currentUserPubkey, 'd1'),
          ],
          nextPageOffset: 1,
        ),
        act: (bloc) => bloc.add(const ProfileRepostedVideosLoadMoreRequested()),
        expect: () => [
          isA<ProfileRepostedVideosState>().having(
            (s) => s.hasMoreContent,
            'hasMoreContent',
            false,
          ),
        ],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'loads next page of videos',
        setUp: () {
          final video3 = createTestVideo(
            id: 'e3',
            pubkey: currentUserPubkey,
            vineId: 'd3',
          );
          when(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          ).thenAnswer((_) async => [video3]);
        },
        build: createBloc,
        seed: () => ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          repostedAddressableIds: [
            createAddressableId(currentUserPubkey, 'd1'),
            createAddressableId(currentUserPubkey, 'd2'),
            createAddressableId(currentUserPubkey, 'd3'),
          ],
          videos: [
            createTestVideo(id: 'e1', pubkey: currentUserPubkey, vineId: 'd1'),
            createTestVideo(id: 'e2', pubkey: currentUserPubkey, vineId: 'd2'),
          ],
        ),
        act: (bloc) => bloc.add(const ProfileRepostedVideosLoadMoreRequested()),
        expect: () => [
          isA<ProfileRepostedVideosState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<ProfileRepostedVideosState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.length, 'videos count', 3)
              .having((s) => s.hasMoreContent, 'hasMoreContent', false),
        ],
      );
    });

    group('close', () {
      test('cancels reposted IDs subscription', () async {
        final bloc = createBloc();

        await bloc.close();

        // After closing, stream events should not cause errors
        expect(
          () => repostedIdsController.add({
            createAddressableId(currentUserPubkey, 'd1'),
          }),
          returnsNormally,
        );
      });
    });

    group('Other user profile (targetUserPubkey)', () {
      setUp(() {
        // Set up fetchUserReposts for other user
        when(() => mockRepostsRepository.fetchUserReposts(any()))
            .thenAnswer((_) async => <String>[]);
      });

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'continues after removal of the last visible video during pagination',
        build: () => createBloc(targetUserPubkey: otherUserPubkey),
        seed: () => ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          repostedAddressableIds: [
            createAddressableId(currentUserPubkey, 'a'),
            createAddressableId(currentUserPubkey, 'b'),
          ],
          videos: [
            createTestVideo(id: 'a', pubkey: currentUserPubkey, vineId: 'a'),
          ],
          nextPageOffset: 1,
        ),
        act: (bloc) async {
          final pending = Completer<List<VideoEvent>>();
          when(
            () => mockVideosRepository.getVideosForList([
              createAddressableId(currentUserPubkey, 'b'),
            ]),
          ).thenAnswer((_) => pending.future);
          bloc.add(const ProfileRepostedVideosLoadMoreRequested());
          await bloc.stream.firstWhere((s) => s.isLoadingMore);
          bloc.add(const ProfileRepostedVideosVideoRemoved('a'));
          await bloc.stream.firstWhere((s) => s.videos.isEmpty);
          pending.complete([
            createTestVideo(id: 'b', pubkey: currentUserPubkey, vineId: 'b'),
          ]);
          await pumpEventQueue();
        },
        verify: (bloc) {
          expect(bloc.state.videos.map((v) => v.id), ['b']);
          expect(bloc.state.nextPageOffset, 1);
          expect(bloc.state.hasMoreContent, isFalse);
        },
      );

      for (final failed in [false, true]) {
        blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
          'continues a superseded page from the refreshed offset (error = $failed)',
          build: () => createBloc(targetUserPubkey: otherUserPubkey),
          seed: () => ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            repostedAddressableIds: [
              createAddressableId(currentUserPubkey, 'first'),
              createAddressableId(currentUserPubkey, 'old'),
            ],
            videos: [
              createTestVideo(
                id: 'first',
                pubkey: currentUserPubkey,
                vineId: 'first',
              ),
            ],
            nextPageOffset: 1,
          ),
          act: (bloc) async {
            final pending = Completer<List<VideoEvent>>();
            final refreshedIds = [
              createAddressableId(currentUserPubkey, 'first'),
              for (var i = 1; i < ProfileTabPagination.pageSize; i++)
                createAddressableId(currentUserPubkey, 'new-$i'),
              createAddressableId(currentUserPubkey, 'last'),
            ];
            when(() => mockRepostsRepository.fetchUserReposts(otherUserPubkey))
                .thenAnswer((_) async => refreshedIds);
            when(
              () => mockVideosRepository.getVideosForList(any()),
            ).thenAnswer((call) async {
              final ids = call.positionalArguments.first as List<String>;
              if (ids.contains(createAddressableId(currentUserPubkey, 'old'))) {
                return pending.future;
              }
              final id = ids.contains(refreshedIds.last) ? 'last' : 'new-1';
              return [
                createTestVideo(id: id, pubkey: currentUserPubkey, vineId: id),
              ];
            });
            bloc.add(const ProfileRepostedVideosLoadMoreRequested());
            await bloc.stream.firstWhere((s) => s.isLoadingMore);
            final sync = Completer<void>();
            bloc.add(ProfileRepostedVideosSyncRequested(completer: sync));
            await sync.future;
            expect(bloc.state.hasMoreContent, isTrue);
            expect(bloc.state.nextPageOffset, ProfileTabPagination.pageSize);
            if (failed) {
              pending.completeError(StateError('superseded'));
            } else {
              pending.complete([
                createTestVideo(
                  id: 'old',
                  pubkey: currentUserPubkey,
                  vineId: 'old',
                ),
              ]);
            }
            await pumpEventQueue();
          },
          verify: (bloc) {
            expect(bloc.state.videos.map((v) => v.id), [
              'first',
              'new-1',
              'last',
            ]);
            expect(bloc.state.hasMoreContent, isFalse);
            expect(bloc.state.isLoadingMore, isFalse);
          },
        );
      }

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'discards an older page after a public refresh removes all activity',
        build: () => createBloc(targetUserPubkey: otherUserPubkey),
        seed: () => ProfileRepostedVideosState(
          status: ProfileRepostedVideosStatus.success,
          repostedAddressableIds: [
            createAddressableId(currentUserPubkey, 'd1'),
            createAddressableId(currentUserPubkey, 'd2'),
          ],
          videos: [
            createTestVideo(id: 'e1', pubkey: currentUserPubkey, vineId: 'd1'),
          ],
          nextPageOffset: 1,
        ),
        act: (bloc) async {
          final page = Completer<List<VideoEvent>>();
          when(() => mockVideosRepository.getVideosForList(any()))
              .thenAnswer((_) => page.future);
          bloc.add(const ProfileRepostedVideosLoadMoreRequested());
          await bloc.stream.firstWhere((s) => s.isLoadingMore);
          final refreshed = Completer<void>();
          bloc.add(ProfileRepostedVideosSyncRequested(completer: refreshed));
          await refreshed.future;
          expect(bloc.state.videos, isEmpty);
          page.complete([
            createTestVideo(id: 'e2', pubkey: currentUserPubkey, vineId: 'd2'),
          ]);
        },
        verify: (bloc) {
          expect(bloc.state.videos, isEmpty);
          expect(bloc.state.repostedAddressableIds, isEmpty);
          expect(bloc.state.nextPageOffset, 0);
          expect(bloc.state.isLoadingMore, isFalse);
        },
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'fetches reposts via repository.fetchUserReposts for other user',
        build: () => createBloc(targetUserPubkey: otherUserPubkey),
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 100),
        expect: () => [
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            hasMoreContent: false,
          ),
        ],
        verify: (_) {
          // Should NOT use syncUserReposts for other users
          verifyNever(() => mockRepostsRepository.syncUserReposts());
          // Should use fetchUserReposts with the target user's pubkey
          verify(() => mockRepostsRepository.fetchUserReposts(otherUserPubkey))
              .called(1);
        },
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'does not subscribe to repository stream for other user profile',
        build: () => createBloc(targetUserPubkey: otherUserPubkey),
        act: (bloc) async {
          bloc.add(const ProfileRepostedVideosSubscriptionRequested());
          await pumpEventQueue();
          // Try to emit on the reposted IDs stream
          repostedIdsController.add({
            createAddressableId(currentUserPubkey, 'd1'),
          });
        },
        wait: const Duration(milliseconds: 100),
        expect: () => <ProfileRepostedVideosState>[],
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'uses syncUserReposts when targetUserPubkey matches current user',
        setUp: () {
          when(() => mockRepostsRepository.syncUserReposts())
              .thenAnswer((_) async => const RepostsSyncResult.empty());
        },
        build: () => createBloc(targetUserPubkey: currentUserPubkey),
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        wait: const Duration(milliseconds: 50),
        expect: () => [
          const ProfileRepostedVideosState(
            status: ProfileRepostedVideosStatus.success,
            hasMoreContent: false,
          ),
        ],
        verify: (_) {
          // Should use syncUserReposts when pubkey matches current user
          verify(() => mockRepostsRepository.syncUserReposts()).called(1);
          // Should NOT use fetchUserReposts for own profile
          verifyNever(() => mockRepostsRepository.fetchUserReposts(any()));
        },
      );

      blocTest<ProfileRepostedVideosBloc, ProfileRepostedVideosState>(
        'resolves public reposts through the REST-first list lookup',
        setUp: () {
          final addressableId1 = createAddressableId(otherUserPubkey, 'd1');
          final video1 = createTestVideo(
            id: '1' * 64,
            pubkey: otherUserPubkey,
            vineId: 'd1',
          );

          when(() => mockRepostsRepository.fetchUserReposts(otherUserPubkey))
              .thenAnswer((_) async => [addressableId1, '2' * 64]);

          when(
            () => mockVideosRepository.getVideosForList([addressableId1]),
          ).thenAnswer((_) async => [video1]);
        },
        build: () => createBloc(targetUserPubkey: otherUserPubkey),
        act: (bloc) => bloc.add(const ProfileRepostedVideosSyncRequested()),
        expect: () => [
          isA<ProfileRepostedVideosState>()
              .having(
                (s) => s.status,
                'status',
                ProfileRepostedVideosStatus.success,
              )
              .having((s) => s.videos.length, 'videos count', 1)
              .having(
                (s) => s.videos.first.pubkey,
                'video pubkey',
                otherUserPubkey,
              ),
        ],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.getVideosByAddressableIds(
              any(),
              cacheResults: any(named: 'cacheResults'),
            ),
          );
        },
      );
    });
  });
}
