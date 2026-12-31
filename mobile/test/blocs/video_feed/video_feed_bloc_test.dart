// ABOUTME: Tests for VideoFeedBloc - unified video feed with mode switching
// ABOUTME: Tests loading, pagination, mode switching, and following changes

// Mutable list literals keep each bloc-test fixture isolated and editable.
// ignore_for_file: prefer_const_literals_to_create_immutables

import 'dart:async';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:analytics/analytics.dart';
import 'package:badge_repository/badge_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:cache_sync/cache_sync.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:feed_tuning_repository/feed_tuning_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart' as nostr;
import 'package:openvine/blocs/video_feed/home_feed_cache.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';
import 'package:openvine/services/auth_service.dart'
    show AuthService, AuthState;
import 'package:openvine/services/classics_warmup.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/feed_bloc_test_helper.dart';
import '../../helpers/test_pubkeys.dart';

class _MockBadgeNostrClient extends Mock implements NostrClient {}

class _MockBadgeFunnelcakeClient extends Mock implements FunnelcakeApiClient {}

class _MockBadgeAuthService extends Mock implements AuthService {}

class _MockBadgeBlocklist extends Mock implements ContentBlocklistRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {
  // These bloc tests supply content policy through the existing stub and
  // have no seen-history service. Cache reads use that same supplied policy.
  @override
  Future<List<VideoEvent>> applyHomeFeedPreferences(
    List<VideoEvent> videos,
  ) async => applyContentPreferences(videos);

  @override
  bool isVideoKnownDeleted(VideoEvent video) => false;

  @override
  bool isBlocked(VideoEvent video) => false;
}

/// A fixed Classics page for the warmup test independent of archive routing.
class _WarmupVideosRepository extends _MockVideosRepository {
  _WarmupVideosRepository(this.videos);

  final List<VideoEvent> videos;

  @override
  Future<HomeFeedResult> getClassicVideos({
    int? limit,
    String? cursor,
    bool skipCache = false,
    bool archiveOnly = false,
  }) async => HomeFeedResult(videos: videos);
}

class _MockBadgeVideoPager extends Mock implements BadgeVideoPager {
  // A real pager reports false until it leaves out a video already seen.
  @override
  bool get seenVideosHidden => false;

  @override
  Set<FeedHiddenReason> get hiddenReasons => const {};
}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockFeedPerformanceTracker extends Mock
    implements FeedPerformanceTracker {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockHomeFeedCache extends Mock implements HomeFeedCache {}

class _MockFeedTuningRepository extends Mock implements FeedTuningRepository {}

class _MockPeopleListsRepository extends Mock
    implements PeopleListsRepository {}

/// No-op cache DAO so the bloc tests never touch the shared on-disk
/// [CacheSync] database. Under CI's parallel test isolates the
/// path_provider-mocked `/tmp/documents` DB is shared, so the cold-start serve
/// path cross-contaminates between tests and fails non-deterministically.
/// Wiring [CacheSync] to a no-op DAO in `setUp` keeps every bloc — whatever
/// factory built it — on the deterministic fresh-load path. Cache-serve
/// behaviour is covered separately by the 'cache-first home feed' group, which
/// injects its own [HomeFeedCache] mock.
class _FakeCacheDao implements CacheDao {
  @override
  Future<CacheEntry?> readEntry(String key) async => null;

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {}

  @override
  Future<void> delete(String key) async {}

  @override
  Future<void> deletePrefix(String prefix) async {}

  @override
  Future<int> totalPayloadBytes() async => 0;

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

class _FakeSharedPreferences extends Fake implements SharedPreferences {}

/// A native store that never accepts a write, as when the disk is full.
class _RefusingPreferencesStore extends InMemorySharedPreferencesStore {
  _RefusingPreferencesStore() : super.empty();

  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;

  @override
  Future<bool> remove(String key) async => false;
}

/// Stands in for the `Error` an unopenable Hive box throws.
class _UnopenableBoxError extends Error {}

/// Preferences whose platform refuses every write, as a full disk does.

/// Preferences that can hold back their next write until released.
class _GatedWrites extends InMemorySharedPreferencesStore {
  _GatedWrites(super.data) : super.withData();

  Completer<void>? _gate;

  void holdNextWrite() => _gate = Completer<void>();

  void release() => _gate?.complete();

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await _gate?.future;
    return super.setValue(valueType, key, value);
  }
}

class _MockSharedPreferences extends Mock implements SharedPreferences {}

void main() {
  group('VideoFeedBloc', () {
    late StreamController<void> badgeSubscriptionChanges;
    var badgeAuthorLoads = 0;
    late _MockVideosRepository mockVideosRepository;
    late _MockFollowRepository mockFollowRepository;
    late _MockCuratedListRepository mockCuratedListRepository;
    late _MockProfileRepository mockProfileRepository;
    late StreamController<List<String>> followingController;
    late StreamController<List<CuratedList>> curatedListsController;
    late VideoFeedBloc savedModeBloc;
    late CuratedListSubscriptionSnapshot latestCuratedSnapshot;

    setUp(() async {
      // Route the disk cache to a no-op DAO so no bloc — whatever factory
      // creates it — reads or writes the shared on-disk CacheSync DB.
      await CacheSync.init(dao: _FakeCacheDao());

      mockVideosRepository = _MockVideosRepository();
      mockFollowRepository = _MockFollowRepository();
      mockCuratedListRepository = _MockCuratedListRepository();
      mockProfileRepository = _MockProfileRepository();
      followingController = StreamController<List<String>>.broadcast();
      curatedListsController = StreamController<List<CuratedList>>.broadcast();

      // Default stubs
      when(
        () => mockFollowRepository.followingStream,
      ).thenAnswer((_) => followingController.stream);
      when(() => mockFollowRepository.followingPubkeys).thenReturn([]);

      when(
        () => mockCuratedListRepository.subscribedListsStream,
      ).thenAnswer((_) => curatedListsController.stream);
      latestCuratedSnapshot = CuratedListSubscriptionSnapshot(
        lists: const [],
        isComplete: true,
      );
      when(() => mockCuratedListRepository.subscriptionSnapshot)
          .thenAnswer((_) => latestCuratedSnapshot);
      when(() => mockCuratedListRepository.subscriptionSnapshots).thenAnswer(
        (_) => mockCuratedListRepository.subscribedListsStream.map((lists) {
          return latestCuratedSnapshot = CuratedListSubscriptionSnapshot(
            lists: lists,
            isComplete:
                mockCuratedListRepository.hasCompleteSubscriptionSnapshot,
          );
        }),
      );
      when(() => mockCuratedListRepository.getSubscribedLists()).thenReturn([]);
      when(
        () => mockCuratedListRepository.hasCompleteSubscriptionSnapshot,
      ).thenReturn(true);

      when(
        () => mockProfileRepository.fetchBatchProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer((_) async => {});
    });

    tearDown(() => followingController.close());
    tearDown(() => curatedListsController.close());

    VideoFeedBloc createBloc({
      FeedTuningRepository? feedTuningRepository,
      FeedPerformanceTracker? feedTracker,
      ClassicFeedSession? classicSession,
    }) => VideoFeedBloc(
      videosRepository: mockVideosRepository,
      classicSession: classicSession,
      followRepository: mockFollowRepository,
      curatedListRepository: mockCuratedListRepository,
      feedTuningRepository: feedTuningRepository,
      feedTracker: feedTracker,
    );

    VideoEvent createTestVideo(
      String id, {
      int? createdAt,
      String pubkey =
          '0000000000000000000000000000000000000000000000000000000000000000',
      String? vineId,
    }) {
      final timestamp =
          createdAt ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return VideoEvent(
        id: id,
        pubkey: pubkey,
        createdAt: timestamp,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp * 1000),
        title: 'Test Video $id',
        videoUrl: 'https://example.com/$id.mp4',
        thumbnailUrl: 'https://example.com/$id.jpg',
        vineId: vineId,
        addressableDTag: vineId,
      );
    }

    List<VideoEvent> createTestVideos(
      int count, {
      int? startTimestamp,
      String idPrefix = 'video',
    }) {
      final baseTimestamp =
          startTimestamp ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
      return List.generate(
        count,
        (i) => createTestVideo(
          '$idPrefix-$i',
          pubkey: (i + 1).toRadixString(16).padLeft(64, '0'),
          createdAt: baseTimestamp - i, // Decreasing timestamps
        ),
      );
    }

    CuratedList createTestList({
      String id = 'list-a',
      String name = 'Best Vines',
      List<String> videoEventIds = const ['video-a', 'video-b'],
    }) {
      final now = DateTime(2026);
      return CuratedList(
        id: id,
        name: name,
        videoEventIds: videoEventIds,
        createdAt: now,
        updatedAt: now,
      );
    }

    /// Page size constant must match the one in video_feed_bloc.dart
    const pageSize = 5;

    test(
      'adaptive Classics keeps Home aligned with its independent queue',
      () async {
        var calls = 0;
        final first = List.generate(
          5,
          (n) => createTestVideo((n + 1).toRadixString(16).padLeft(64, '0')),
        );
        final fresh = List.generate(
          2,
          (n) => createTestVideo((n + 10).toRadixString(16).padLeft(64, '0')),
        );
        when(
          () => mockVideosRepository.applyContentPreferences(
            any(),
            includeUnavailable: any(named: 'includeUnavailable'),
            onHidden: any(named: 'onHidden'),
          ),
        ).thenAnswer((i) => i.positionalArguments.single as List<VideoEvent>);
        final session = ClassicFeedSession(
          loadPage: (_) async => HomeFeedResult(
            videos: ++calls == 1 ? first : fresh,
            paginationCursor: 'next-$calls',
            hasMore: true,
            recommendationPageCount: 1,
          ),
        );
        final bloc = createBloc(classicSession: session);
        addTearDown(bloc.close);
        final loaded = bloc.stream.firstWhere(
          (s) =>
              s.status == VideoFeedStatus.success && s.mode == FeedMode.classic,
        );
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await loaded;
        final adapted = bloc.stream.firstWhere(
          (s) => s.videos.any((v) => v.id == fresh.first.id),
        );
        bloc.add(const VideoFeedActiveIndexChanged(1));
        await adapted;
        expect(bloc.state.currentIndex, 1);
        expect(
          bloc.state.videos.map((v) => v.id),
          [...first.take(3), ...fresh].map((v) => v.id),
        );
        expect(bloc.state.videos, session.state.videos);
      },
    );

    test('adaptive Home clears a removed final classic', () async {
      final removed = StreamController<String>.broadcast(sync: true);
      addTearDown(removed.close);
      final video = createTestVideo('1' * 64);
      when(
        () => mockVideosRepository.applyContentPreferences(
          any(),
          includeUnavailable: any(named: 'includeUnavailable'),
          onHidden: any(named: 'onHidden'),
        ),
      ).thenAnswer((i) => i.positionalArguments.single as List<VideoEvent>);
      final session = ClassicFeedSession(
        removedVideoIds: removed.stream,
        loadPage: (_) async => HomeFeedResult(
          videos: [video],
          hasMore: false,
          recommendationPageCount: 1,
        ),
      );
      final bloc = createBloc(classicSession: session);
      addTearDown(bloc.close);
      final loaded = bloc.stream.firstWhere(
        (s) =>
            s.status == VideoFeedStatus.success && s.mode == FeedMode.classic,
      );
      bloc.add(const VideoFeedStarted(mode: FeedMode.classic, forceMode: true));
      await loaded;
      removed.add(video.id);
      await pumpEventQueue();
      expect(session.state.videos, isEmpty);
      expect(bloc.state.videos, isEmpty);
      expect(bloc.state.currentIndex, 0);
    });

    group('For You creator preferences', () {
      test('reduces repeat appearances without hiding the creator', () async {
        final viewer = testPubkeyFromSeed(1);
        final creator = testPubkeyFromSeed(2);
        final otherCreator = testPubkeyFromSeed(3);
        SharedPreferences.setMockInitialValues({
          'for_you_show_less:$viewer': [creator],
        });
        final prefs = await SharedPreferences.getInstance();
        final videos = [
          for (var i = 1; i <= 6; i++)
            createTestVideo(
              i.toString() * 64,
              pubkey: i == 2 || i == 5 ? otherCreator : creator,
            ),
        ];
        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: viewer,
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(
            videos: videos,
            hasMore: true,
            paginationCursor: 'p2',
          ),
        );
        final next = [
          createTestVideo('7' * 64, pubkey: creator),
          createTestVideo('8' * 64, pubkey: creator),
        ];
        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: viewer,
            cursor: 'p2',
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(
            videos: [videos.first, ...next],
            hasMore: false,
          ),
        );
        final bloc = VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          userPubkey: viewer,
          sharedPreferences: prefs,
        );
        addTearDown(bloc.close);
        final loaded = bloc.stream.firstWhere(
          (s) =>
              s.status == VideoFeedStatus.success ||
              s.status == VideoFeedStatus.failure,
        );
        bloc.add(const VideoFeedStarted());
        expect((await loaded).videos, [
          videos[0],
          videos[1],
          videos[4],
          videos[5],
        ]);
        final prefix = bloc.state.videos;
        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(bloc.state.videos, [...prefix, next.first]);
        expect(bloc.state.hasMore, isFalse);
      });

      test('leaves the Following feed as it is', () async {
        final viewer = testPubkeyFromSeed(1);
        final creator = testPubkeyFromSeed(2);
        SharedPreferences.setMockInitialValues({
          ForYouCreatorPreferences.storageKey(viewer): [creator],
        });
        final prefs = await SharedPreferences.getInstance();
        final videos = [
          for (var i = 1; i <= 4; i++)
            createTestVideo(
              i.toString() * 64,
              pubkey: creator,
              createdAt: 1000 - i,
            ),
        ];
        when(() => mockFollowRepository.followingPubkeys).thenReturn([creator]);
        when(
          () => mockVideosRepository.getHomeFeedVideos(
            authors: any(named: 'authors'),
            videoRefs: any(named: 'videoRefs'),
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer(
          (call) async => switch (call.namedArguments[#cursor]) {
            null => HomeFeedResult(
              videos: videos.sublist(0, 2),
              hasMore: true,
              paginationCursor: 'page-2',
            ),
            _ => HomeFeedResult(videos: videos.sublist(2), hasMore: false),
          },
        );
        final bloc = VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          userPubkey: viewer,
          sharedPreferences: prefs,
        );
        addTearDown(bloc.close);

        bloc.add(const VideoFeedStarted(mode: FeedMode.following));
        await pumpEventQueue();
        expect(bloc.state.videos, videos.sublist(0, 2));

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(bloc.state.videos, videos);
      });
    });

    group('New feed creator limit', () {
      test('keeps two videos per creator in chronological order', () async {
        final videos = [
          createTestVideo('1' * 64, createdAt: 600),
          createTestVideo('2' * 64, createdAt: 500, pubkey: '1' * 64),
          createTestVideo('3' * 64, createdAt: 400),
          createTestVideo('4' * 64, createdAt: 300),
          createTestVideo('5' * 64, createdAt: 200, pubkey: '2' * 64),
        ];
        when(
          () => mockVideosRepository.getNewVideos(
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(videos: videos, hasMore: false),
        );
        final bloc = createBloc();
        addTearDown(bloc.close);

        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();

        expect(bloc.state.videos, [videos[0], videos[1], videos[2], videos[4]]);
      });

      test('skips capped pages using unfiltered timestamps', () async {
        final first = [
          createTestVideo('1' * 64, createdAt: 600),
          createTestVideo('2' * 64, createdAt: 500),
          createTestVideo('3' * 64, createdAt: 400),
        ];
        final hidden = [createTestVideo('4' * 64, createdAt: 300)];
        final next = createTestVideo(
          '5' * 64,
          createdAt: 200,
          pubkey: '1' * 64,
        );
        when(
          () => mockVideosRepository.getNewVideos(
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((call) async {
          return switch (call.namedArguments[#until]) {
            null => HomeFeedResult(videos: first, hasMore: true),
            400 => HomeFeedResult(videos: hidden, hasMore: true),
            300 => HomeFeedResult(videos: [next], hasMore: false),
            _ => throw StateError('Unexpected pagination timestamp'),
          };
        });
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(bloc.state.videos, [first[0], first[1], next]);
        expect(bloc.state.hasMore, isFalse);
        expect(bloc.state.isLoadingMore, isFalse);
      });

      test(
        'stops when a duplicate-only walk returns to an earlier cursor',
        () async {
          final shown = createTestVideo('1' * 64);
          final requests = <String>[];
          when(
            () => mockVideosRepository.getNewVideos(
              cursor: any(named: 'cursor'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((call) async {
            final cursor = call.namedArguments[#cursor] as String?;
            if (cursor != null) requests.add(cursor);
            // Leave a finite exit even if a cycle goes undetected.
            return HomeFeedResult(
              videos: [shown],
              hasMore: requests.length < 3,
              paginationCursor: cursor == 'second' ? 'third' : 'second',
            );
          });
          final bloc = createBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
          await pumpEventQueue();
          expect(bloc.state.videos, [shown]);

          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();

          expect(requests, ['second', 'third']);
          expect(bloc.state.videos, [shown]);
          expect(bloc.state.hasMore, isFalse);
          expect(bloc.state.isLoadingMore, isFalse);
        },
      );

      for (final visibleAtLimit in [false, true]) {
        test(
          'bounds capped pages and considers the final page (visible: $visibleAtLimit)',
          () async {
            final first = [
              createTestVideo('1' * 64, createdAt: 600),
              createTestVideo('2' * 64, createdAt: 500),
            ];
            final next = createTestVideo(
              '3' * 64,
              createdAt: 300,
              pubkey: '1' * 64,
            );
            var requests = 0;
            when(
              () => mockVideosRepository.getNewVideos(
                until: any(named: 'until'),
                skipCache: any(named: 'skipCache'),
                revalidate: any(named: 'revalidate'),
              ),
            ).thenAnswer((call) async {
              final until = call.namedArguments[#until] as int?;
              if (until == null) {
                return HomeFeedResult(videos: first, hasMore: true);
              }
              requests++;
              final hidden = createTestVideo(
                (requests + 3).toRadixString(16).padLeft(64, '0'),
                createdAt: until - 1,
              );
              return HomeFeedResult(
                videos: [
                  if (visibleAtLimit && requests == maxSeenOnlyFeedPages)
                    next
                  else
                    hidden,
                ],
                hasMore: requests <= maxSeenOnlyFeedPages,
              );
            });

            final bloc = createBloc();
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
            await pumpEventQueue();
            expect(bloc.state.videos, first);

            bloc.add(const VideoFeedLoadMoreRequested());
            await pumpEventQueue();

            expect(requests, maxSeenOnlyFeedPages);
            expect(bloc.state.videos, [...first, if (visibleAtLimit) next]);
            expect(bloc.state.hasMore, visibleAtLimit);
            expect(bloc.state.isLoadingMore, isFalse);
          },
        );
      }

      test('retries a failed page after the pages it skipped', () async {
        final first = [
          createTestVideo('1' * 64, createdAt: 600),
          createTestVideo('2' * 64, createdAt: 500),
        ];
        final hidden = createTestVideo('3' * 64, createdAt: 400);
        final next = createTestVideo(
          '4' * 64,
          createdAt: 300,
          pubkey: '1' * 64,
        );
        final requested = <String?>[];
        var failThirdPage = true;
        when(
          () => mockVideosRepository.getNewVideos(
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((call) async {
          final cursor = call.namedArguments[#cursor] as String?;
          requested.add(cursor);
          switch (cursor) {
            case null:
              return HomeFeedResult(
                videos: first,
                hasMore: true,
                paginationCursor: 'page-2',
              );
            case 'page-2':
              return HomeFeedResult(
                videos: [hidden],
                hasMore: true,
                paginationCursor: 'page-3',
              );
            case 'page-3' when failThirdPage:
              failThirdPage = false;
              throw Exception('Temporary network failure');
            case 'page-3':
              return HomeFeedResult(videos: [next], hasMore: false);
          }
          throw StateError('Unexpected cursor $cursor');
        });
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(bloc.state.videos, first);
        expect(bloc.state.hasMore, isTrue);
        expect(bloc.state.isLoadingMore, isFalse);

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(requested, [null, 'page-2', 'page-3', 'page-3']);
        expect(bloc.state.videos, [...first, next]);
      });

      test('retries a failed until page after the pages it skipped', () async {
        final first = [
          createTestVideo('1' * 64, createdAt: 600),
          createTestVideo('2' * 64, createdAt: 500),
          createTestVideo('3' * 64, createdAt: 400),
        ];
        final hidden = createTestVideo('4' * 64, createdAt: 300);
        final next = createTestVideo(
          '5' * 64,
          createdAt: 200,
          pubkey: '1' * 64,
        );
        final requested = <int?>[];
        var failOlderPage = true;
        when(
          () => mockVideosRepository.getNewVideos(
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((call) async {
          final until = call.namedArguments[#until] as int?;
          requested.add(until);
          switch (until) {
            case null:
              return HomeFeedResult(videos: first, hasMore: true);
            case 400:
              return HomeFeedResult(videos: [hidden], hasMore: true);
            case 300 when failOlderPage:
              failOlderPage = false;
              throw Exception('Temporary network failure');
            case 300:
              return HomeFeedResult(videos: [next], hasMore: false);
          }
          throw StateError('Unexpected request until $until');
        });
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(requested, [null, 400, 300, 300]);
        expect(bloc.state.videos, [first[0], first[1], next]);
      });

      test('retries by until when a skipped page ends the cursors', () async {
        final first = [
          createTestVideo('1' * 64, createdAt: 600),
          createTestVideo('2' * 64, createdAt: 500),
        ];
        final hidden = createTestVideo('3' * 64, createdAt: 400);
        final next = createTestVideo(
          '4' * 64,
          createdAt: 300,
          pubkey: '1' * 64,
        );
        final requested = <String>[];
        var failUntilPage = true;
        when(
          () => mockVideosRepository.getNewVideos(
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((call) async {
          final cursor = call.namedArguments[#cursor] as String?;
          final until = call.namedArguments[#until] as int?;
          requested.add(cursor ?? 'until:$until');
          if (cursor == null && until == null) {
            return HomeFeedResult(
              videos: first,
              hasMore: true,
              paginationCursor: 'page-2',
            );
          }
          if (cursor == 'page-2') {
            return HomeFeedResult(videos: [hidden], hasMore: true);
          }
          if (until == 400 && failUntilPage) {
            failUntilPage = false;
            throw Exception('Temporary network failure');
          }
          if (until == 400) {
            return HomeFeedResult(videos: [next], hasMore: false);
          }
          throw StateError('Unexpected request $cursor $until');
        });
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(requested, ['until:null', 'page-2', 'until:400', 'until:400']);
        expect(bloc.state.videos, [...first, next]);
      });

      test('ends on an until page that brings no older row', () async {
        final first = [
          createTestVideo('1' * 64, createdAt: 600),
          createTestVideo('2' * 64, createdAt: 500),
          createTestVideo('3' * 64, createdAt: 400),
        ];
        final sameSecond = createTestVideo('4' * 64, createdAt: 400);
        var untilRequests = 0;
        when(
          () => mockVideosRepository.getNewVideos(
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((call) async {
          final until = call.namedArguments[#until] as int?;
          if (until == null) {
            return HomeFeedResult(videos: first, hasMore: true);
          }
          if (until == 400 && untilRequests++ == 0) {
            return HomeFeedResult(videos: [sameSecond], hasMore: true);
          }
          throw StateError('Unexpected request until $until');
        });
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(untilRequests, equals(1));
        expect(bloc.state.videos, [first[0], first[1]]);
        expect(bloc.state.hasMore, isFalse);
        expect(bloc.state.isLoadingMore, isFalse);
      });

      test('drops a skipped walk that a refresh replaced', () async {
        final first = [
          createTestVideo('1' * 64, createdAt: 600),
          createTestVideo('2' * 64, createdAt: 500),
        ];
        final hidden = createTestVideo('3' * 64, createdAt: 400);
        final refreshed = [
          createTestVideo('5' * 64, createdAt: 900, pubkey: '1' * 64),
          createTestVideo('6' * 64, createdAt: 800, pubkey: '2' * 64),
        ];
        final stale = createTestVideo(
          '4' * 64,
          createdAt: 300,
          pubkey: '3' * 64,
        );
        final heldPage = Completer<HomeFeedResult>();
        when(
          () => mockVideosRepository.getNewVideos(
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((call) {
          final cursor = call.namedArguments[#cursor] as String?;
          final refreshing = call.namedArguments[#skipCache] == true;
          return switch (cursor) {
            null when refreshing => Future.value(
              HomeFeedResult(videos: refreshed, hasMore: false),
            ),
            null => Future.value(
              HomeFeedResult(
                videos: first,
                hasMore: true,
                paginationCursor: 'page-2',
              ),
            ),
            'page-2' => Future.value(
              HomeFeedResult(
                videos: [hidden],
                hasMore: true,
                paginationCursor: 'page-3',
              ),
            ),
            'page-3' => heldPage.future,
            _ => throw StateError('Unexpected cursor $cursor'),
          };
        });
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        bloc.add(const VideoFeedRefreshRequested());
        await pumpEventQueue();
        expect(bloc.state.videos, refreshed);

        heldPage.complete(HomeFeedResult(videos: [stale], hasMore: false));
        await pumpEventQueue();

        expect(bloc.state.videos, refreshed);
      });

      test('does not count a repeated video as a new one', () async {
        final shown = [
          createTestVideo('1' * 64, createdAt: 600, pubkey: '1' * 64),
          createTestVideo('2' * 64, createdAt: 500),
          createTestVideo('3' * 64, createdAt: 400),
        ];
        final capped = createTestVideo('4' * 64, createdAt: 300);
        final next = createTestVideo(
          '5' * 64,
          createdAt: 200,
          pubkey: '2' * 64,
        );
        when(
          () => mockVideosRepository.getNewVideos(
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer(
          (call) async => switch (call.namedArguments[#cursor]) {
            null => HomeFeedResult(
              videos: shown,
              hasMore: true,
              paginationCursor: 'page-2',
            ),
            'page-2' => HomeFeedResult(
              videos: [shown.first, capped],
              hasMore: true,
              paginationCursor: 'page-3',
            ),
            'page-3' => HomeFeedResult(videos: [next], hasMore: false),
            _ => throw StateError('Unexpected cursor'),
          },
        );
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();

        expect(bloc.state.videos, [...shown, next]);
        expect(bloc.state.hasMore, isFalse);
      });
    });

    for (final repeatsCursor in [false, true]) {
      test(
        'New caps opaque pages without looping: repeated cursor $repeatsCursor',
        () async {
          final first = [createTestVideo('1' * 64), createTestVideo('2' * 64)];
          final hidden = createTestVideo('3' * 64);
          final next = createTestVideo('4' * 64, pubkey: '1' * 64);
          var secondPageRequests = 0;
          when(
            () => mockVideosRepository.getNewVideos(
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((call) async {
            final cursor = call.namedArguments[#cursor];
            // A walk that never stops would starve the test's timers and hang
            // it, so fail on the first repeated request instead.
            if (cursor == 'page-2' && secondPageRequests++ > 0) {
              throw StateError('page-2 requested twice');
            }
            return switch (cursor) {
              null => HomeFeedResult(
                videos: first,
                hasMore: true,
                paginationCursor: 'page-2',
              ),
              'page-2' => HomeFeedResult(
                videos: [hidden],
                hasMore: true,
                paginationCursor: repeatsCursor ? 'page-2' : 'page-3',
              ),
              'page-3' => HomeFeedResult(videos: [next], hasMore: false),
              _ => throw StateError('Unexpected cursor'),
            };
          });
          final bloc = createBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
          await pumpEventQueue();

          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();

          expect(bloc.state.videos, repeatsCursor ? first : [...first, next]);
          expect(bloc.state.hasMore, isFalse);
          expect(bloc.state.isLoadingMore, isFalse);
          expect(secondPageRequests, equals(1));
        },
      );
    }

    test('initial state is correct', () {
      final bloc = createBloc();
      addTearDown(bloc.close);
      expect(bloc.state.status, VideoFeedStatus.loading);
      expect(bloc.state.videos, isEmpty);
      expect(bloc.state.mode, FeedMode.forYou);
      expect(bloc.state.hasMore, isTrue);
      expect(bloc.state.isLoadingMore, isFalse);
      expect(bloc.state.error, isNull);
    });

    blocTest<VideoFeedBloc, VideoFeedBlocState>(
      'emits immutable operation ownership alongside load and close',
      setUp: () {
        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((_) async => HomeFeedResult(videos: createTestVideos(1)));
      },
      build: createBloc,
      act: (bloc) => bloc.add(const VideoFeedStarted()),
      expect: () => containsAllInOrder([
        isA<VideoFeedBlocState>()
            .having((s) => s.status, 'status', VideoFeedStatus.loading)
            .having((s) => s.coordination.loadGeneration, 'before load', 0),
        isA<VideoFeedBlocState>()
            .having((s) => s.status, 'status', VideoFeedStatus.loading)
            .having((s) => s.coordination.loadGeneration, 'active load', 1),
        isA<VideoFeedBlocState>().having(
          (s) => s.status,
          'status',
          VideoFeedStatus.success,
        ),
        isA<VideoFeedBlocState>().having(
          (s) => s.coordination.isClosing,
          'closing',
          isTrue,
        ),
      ]),
    );

    group('feed tuning', () {
      late _MockFeedTuningRepository tuningRepository;
      late VideoEvent tunedVideo;

      feedBlocTest(
        'publishes a tuning signal for the target video',
        setUp: () {
          tuningRepository = _MockFeedTuningRepository();
          tunedVideo = createTestVideo('tuned-video');
          when(
            () => tuningRepository.tune(
              video: tunedVideo,
              direction: FeedTuningDirection.more,
            ),
          ).thenAnswer((_) async => 'published-tuning-event-id');
        },
        build: () => createBloc(feedTuningRepository: tuningRepository),
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [tunedVideo],
        ),
        act: (bloc) => bloc.add(
          const VideoFeedTuningSwipeCommitted(
            videoId: 'tuned-video',
            direction: FeedTuningDirection.more,
          ),
        ),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((state) => state.tuningActionSequence, 'sequence', 1)
              .having(
                (state) => state.lastTuningAction,
                'lastTuningAction',
                isA<VideoFeedTuningAction>()
                    .having(
                      (action) => action.videoId,
                      'videoId',
                      'tuned-video',
                    )
                    .having(
                      (action) => action.direction,
                      'direction',
                      FeedTuningDirection.more,
                    )
                    .having((action) => action.sequence, 'sequence', 1)
                    .having(
                      (action) => action.publishedEventId,
                      'publishedEventId',
                      'published-tuning-event-id',
                    ),
              ),
        ],
        verify: (_) {
          verify(
            () => tuningRepository.tune(
              video: tunedVideo,
              direction: FeedTuningDirection.more,
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'undo retracts a published tuning signal',
        setUp: () {
          tuningRepository = _MockFeedTuningRepository();
          when(
            () => tuningRepository.undo('published-tuning-event-id'),
          ).thenAnswer((_) async {});
        },
        build: () => createBloc(feedTuningRepository: tuningRepository),
        act: (bloc) => bloc.add(
          const VideoFeedTuningUndoRequested('published-tuning-event-id'),
        ),
        expect: () => <VideoFeedBlocState>[],
        verify: (_) {
          verify(
            () => tuningRepository.undo('published-tuning-event-id'),
          ).called(1);
        },
      );

      late List<ClassicRecommendationsRequest> classicsRequests;
      late ClassicFeedSession classicsSession;

      /// Starts Home on adaptive Classics with [tunedVideo] as its only
      /// classic, recording every request the session sends.
      Future<VideoFeedBloc> startAdaptiveClassics() async {
        tuningRepository = _MockFeedTuningRepository();
        tunedVideo = createTestVideo('c' * 64);
        classicsRequests = [];
        when(
          () => mockVideosRepository.applyContentPreferences(
            any(),
            includeUnavailable: any(named: 'includeUnavailable'),
            onHidden: any(named: 'onHidden'),
          ),
        ).thenAnswer((i) => i.positionalArguments.single as List<VideoEvent>);
        classicsSession = ClassicFeedSession(
          loadPage: (request) async {
            classicsRequests.add(request);
            return HomeFeedResult(
              videos: [tunedVideo],
              hasMore: false,
              recommendationPageCount: 1,
            );
          },
        );
        final bloc = createBloc(
          feedTuningRepository: tuningRepository,
          classicSession: classicsSession,
        );
        addTearDown(bloc.close);
        final loaded = bloc.stream.firstWhere(
          (s) =>
              s.status == VideoFeedStatus.success && s.mode == FeedMode.classic,
        );
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await loaded;
        await classicsSession.settled;
        return bloc;
      }

      Future<void> swipeClassic(
        VideoFeedBloc bloc,
        FeedTuningDirection direction,
      ) async {
        when(
          () => tuningRepository.tune(video: tunedVideo, direction: direction),
        ).thenAnswer((_) async => 'published-tuning-event-id');
        final recorded = bloc.stream.firstWhere(
          (s) => s.lastTuningAction?.videoId == tunedVideo.id,
        );
        bloc.add(
          VideoFeedTuningSwipeCommitted(
            videoId: tunedVideo.id,
            direction: direction,
          ),
        );
        await recorded;
        await classicsSession.settled;
      }

      group(VideoFeedTuningSwipeCommitted, () {
        test(
          'sends a "more" swipe on a classic as positive Classics feedback',
          () async {
            final bloc = await startAdaptiveClassics();

            await swipeClassic(bloc, FeedTuningDirection.more);

            expect(
              classicsRequests.last.recentInteractions,
              equals([
                ClassicFeedInteraction(
                  videoId: tunedVideo.id,
                  signal: ClassicFeedSignal.positive,
                ),
              ]),
            );
          },
        );

        test(
          'sends a "less" swipe on a classic as less Classics feedback',
          () async {
            final bloc = await startAdaptiveClassics();

            await swipeClassic(bloc, FeedTuningDirection.less);

            expect(
              classicsRequests.last.recentInteractions,
              equals([
                ClassicFeedInteraction(
                  videoId: tunedVideo.id,
                  signal: ClassicFeedSignal.less,
                ),
              ]),
            );
          },
        );
      });

      group(VideoFeedTuningUndoRequested, () {
        test(
          'drops the undone classic from the next adaptive request',
          () async {
            final bloc = await startAdaptiveClassics();
            await swipeClassic(bloc, FeedTuningDirection.more);
            expect(classicsRequests.last.recentInteractions, hasLength(1));
            final requestsBeforeUndo = classicsRequests.length;
            when(
              () => tuningRepository.undo('published-tuning-event-id'),
            ).thenAnswer((_) async {});

            bloc.add(
              const VideoFeedTuningUndoRequested('published-tuning-event-id'),
            );
            await pumpEventQueue();
            await classicsSession.settled;

            expect(classicsRequests.last.recentInteractions, isEmpty);
            expect(classicsRequests, hasLength(requestsBeforeUndo + 1));
          },
        );
      });
    });

    group('VideoFeedBlocState', () {
      test('isLoaded returns true when status is success', () {
        const initialState = VideoFeedBlocState();
        const successState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
        );

        expect(initialState.isLoaded, isFalse);
        expect(successState.isLoaded, isTrue);
      });

      test('isLoading returns true when status is loading', () {
        const initialState = VideoFeedBlocState();

        expect(initialState.isLoading, isTrue);
      });

      test('isEmpty returns true when success with no videos', () {
        const emptyState = VideoFeedBlocState(status: VideoFeedStatus.success);
        final loadedState = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [createTestVideo('v1')],
        );

        expect(emptyState.isEmpty, isTrue);
        expect(loadedState.isEmpty, isFalse);
      });

      test('copyWith maps legacy latest mode to New Videos source', () {
        const state = VideoFeedBlocState();

        final updated = state.copyWith(
          status: VideoFeedStatus.success,
          mode: FeedMode.latest,
        );

        expect(updated.status, VideoFeedStatus.success);
        expect(updated.mode, FeedMode.latest);
        expect(updated.source, const VideoFeedSource.newVideos());
      });

      test('copyWith preserves values when not specified', () {
        const state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
        );

        final updated = state.copyWith();

        expect(updated.status, VideoFeedStatus.success);
        expect(updated.mode, FeedMode.following);
      });

      test('copyWith clearError removes error', () {
        const state = VideoFeedBlocState(error: VideoFeedError.loadFailed);

        final updated = state.copyWith(clearError: true);

        expect(updated.error, isNull);
      });
    });

    void stubConfirmedFollowingReadiness() {
      when(() => mockFollowRepository.isFollowingConfirmedByRelay)
          .thenReturn(true);
      when(() => mockFollowRepository.initialized).thenAnswer((_) async {});
    }

    group('VideoFeedStarted', () {
      setUp(stubConfirmedFollowingReadiness);
      feedBlocTest(
        'emits [loading, success] when home feed loads successfully',
        setUp: () {
          final videos = createTestVideos(pageSize);
          final authors = ['author1', 'author2'];

          when(() => mockFollowRepository.followingPubkeys).thenReturn(authors);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: authors,
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: videos,
              paginationCursor: 'next-page',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize)
              .having((s) => s.mode, 'mode', FeedMode.following)
              .having((s) => s.hasMore, 'hasMore', true),
        ],
      );

      feedBlocTest(
        'applies background Nostr enrichment to following feed videos',
        setUp: () {
          final authors = ['author1'];
          final compactVideo = createTestVideo('video-1').copyWith(
            rawTags: const {
              'd': 'video-1',
              'url': 'https://example.com/video-1.mp4',
              'title': 'REST row',
              'thumb': 'https://example.com/video-1.jpg',
            },
          );

          when(() => mockFollowRepository.followingPubkeys).thenReturn(authors);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: authors,
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: [compactVideo]));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          enrichVideos: (videos) async => [
            videos.single.copyWith(
              rawTags: {
                ...videos.single.rawTags,
                'verification': 'verified_mobile',
                'proofmode': '{}',
              },
            ),
          ],
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        wait: const Duration(milliseconds: 100),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having(
                (s) => s.videos.single.hasProofMode,
                'proof before',
                isFalse,
              ),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having(
                (s) => s.videos.single.hasProofMode,
                'proof after',
                isTrue,
              )
              .having(
                (s) => s.videos.single.rawTags['verification'],
                'verification tag',
                'verified_mobile',
              ),
        ],
      );

      test(
        'a late partial enrichment keeps the series already loaded',
        () async {
          final authors = ['author1'];
          final episode = createTestVideo('episode');
          final neighbor = createTestVideo('neighbor');
          final nextPage = createTestVideo('next-page');
          final series = '30005:${episode.pubkey}:our-story';
          final initialEnrichment = Completer<List<VideoEvent>>();
          final paginationEnrichment = Completer<List<VideoEvent>>();

          when(() => mockFollowRepository.followingPubkeys).thenReturn(authors);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: authors,
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((invocation) async {
            if (invocation.namedArguments[#cursor] != null) {
              return HomeFeedResult(videos: [nextPage], hasMore: false);
            }
            return HomeFeedResult(
              videos: [episode, neighbor],
              paginationCursor: 'next-page',
              hasMore: true,
            );
          });

          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            enrichVideos: (videos) => videos.length == 2
                ? initialEnrichment.future
                : paginationEnrichment.future,
          );
          addTearDown(bloc.close);

          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();

          paginationEnrichment.complete([
            episode.copyWith(seriesCoordinate: series),
            neighbor,
            nextPage,
          ]);
          await pumpEventQueue();
          expect(bloc.state.videos.first.seriesCoordinate, equals(series));

          initialEnrichment.complete([
            episode,
            neighbor.copyWith(title: 'Enriched neighbor'),
          ]);
          await pumpEventQueue();

          expect(bloc.state.videos[1].title, equals('Enriched neighbor'));
          expect(bloc.state.videos.first.seriesCoordinate, equals(series));
        },
      );

      test(
        'ignores stale background enrichment after switching sources',
        () async {
          final authors = ['author1'];
          final compactVideo = createTestVideo('video-1').copyWith(
            rawTags: const {
              'd': 'video-1',
              'url': 'https://example.com/video-1.mp4',
              'title': 'REST row',
              'thumb': 'https://example.com/video-1.jpg',
            },
          );
          final newVideos = createTestVideos(2, idPrefix: 'new');
          final enrichment = Completer<List<VideoEvent>>();
          var enrichCallCount = 0;

          when(() => mockFollowRepository.followingPubkeys).thenReturn(authors);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: authors,
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: [compactVideo]));
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: newVideos));

          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            enrichVideos: (videos) {
              enrichCallCount += 1;
              if (enrichCallCount == 1) return enrichment.future;
              return Future.value(videos);
            },
          );
          addTearDown(bloc.close);

          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          expect(bloc.state.videos.map((video) => video.id), ['video-1']);

          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.newVideos()));
          await pumpEventQueue();
          expect(bloc.state.source, const VideoFeedSource.newVideos());
          expect(bloc.state.videos.map((video) => video.id), [
            'new-0',
            'new-1',
          ]);

          enrichment.complete([
            compactVideo.copyWith(
              rawTags: {
                ...compactVideo.rawTags,
                'verification': 'verified_mobile',
                'proofmode': '{}',
              },
            ),
          ]);
          await pumpEventQueue();
          await pumpEventQueue();

          expect(bloc.state.source, const VideoFeedSource.newVideos());
          expect(bloc.state.videos.map((video) => video.id), [
            'new-0',
            'new-1',
          ]);
          expect(
            bloc.state.videos.any(
              (video) => video.rawTags.containsKey('proofmode'),
            ),
            isFalse,
          );
        },
      );

      feedBlocTest(
        'reports unexpected background enrichment failures as Reportable',
        setUp: () {
          final authors = ['author1'];
          final compactVideo = createTestVideo('video-1').copyWith(
            rawTags: const {
              'd': 'video-1',
              'url': 'https://example.com/video-1.mp4',
              'title': 'REST row',
              'thumb': 'https://example.com/video-1.jpg',
            },
          );

          when(() => mockFollowRepository.followingPubkeys).thenReturn(authors);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: authors,
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: [compactVideo]));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          enrichVideos: (_) async => throw StateError('enrichment broke'),
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        wait: const Duration(milliseconds: 100),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 1),
        ],
        errors: () => [
          isA<Reportable<Object>>()
              .having(
                (error) => error.context,
                'context',
                '_scheduleNostrEnrichment',
              )
              .having(
                (error) => error.unwrap(),
                'inner error',
                isA<StateError>(),
              ),
        ],
      );

      feedBlocTest(
        'maps legacy latest start mode to New Videos',
        setUp: () {
          final videos = createTestVideos(5);

          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted(mode: FeedMode.latest)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.latest),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.mode, 'mode', FeedMode.latest)
              .having((s) => s.videos.length, 'videos count', 5)
              .having((s) => s.hasMore, 'hasMore', isTrue),
        ],
      );

      feedBlocTest(
        'loads recommendations when forYou mode is specified',
        setUp: () {
          final videos = createTestVideos(5);
          final authors = ['author1', 'author2'];

          when(() => mockFollowRepository.followingPubkeys).thenReturn(authors);
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          const VideoFeedBlocState(),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.mode, 'mode', FeedMode.forYou),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).called(1);
          verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          );
        },
      );

      feedBlocTest(
        'marks forYou exhausted when recommendations omit next cursor',
        setUp: () {
          final videos = createTestVideos(5);

          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: videos, hasMore: true),
          );
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          const VideoFeedBlocState(),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.mode, 'mode', FeedMode.forYou)
              .having((s) => s.hasMore, 'hasMore', false),
        ],
      );

      test('For You clears the reason after a successful retry', () async {
        var hidden = true;
        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            revalidate: any(named: 'revalidate'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer(
          (_) async => hidden
              ? const HomeFeedResult(
                  videos: [],
                  hasMore: false,
                  hiddenReasons: {FeedHiddenReason.camera},
                )
              : HomeFeedResult(
                  videos: [createTestVideo('now-visible')],
                  hasMore: false,
                ),
        );
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted());
        await pumpEventQueue();
        expect(bloc.state.hiddenReasons, {FeedHiddenReason.camera});
        hidden = false;
        bloc.add(const VideoFeedRefreshRequested());
        await pumpEventQueue();
        expect(bloc.state.videos.single.id, 'now-visible');
        expect(bloc.state.hiddenReasons, isEmpty);
      });

      test(
        'continues an empty opening For You page when it has a cursor',
        () async {
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => const HomeFeedResult(
              videos: [],
              paginationCursor: 'older',
              hasMore: true,
            ),
          );
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              cursor: 'older',
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [createTestVideo('older-video')],
              hasMore: false,
            ),
          );
          final bloc = createBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted());
          await pumpEventQueue();

          expect(bloc.state.videos.map((v) => v.id), ['older-video']);
          expect(bloc.state.hasMore, isFalse);
        },
      );

      feedBlocTest(
        'restores saved following mode from SharedPreferences before loading',
        setUp: () async {
          final videos = createTestVideos(5);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': FeedMode.following.name,
          });
          final sharedPreferences = await SharedPreferences.getInstance();

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));

          when(
            () => mockFollowRepository.followingStream,
          ).thenAnswer((_) => followingController.stream);

          when(
            () => mockCuratedListRepository.subscribedListsStream,
          ).thenAnswer((_) => curatedListsController.stream);

          savedModeBloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: sharedPreferences,
          );
        },
        build: () => savedModeBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.mode, 'mode', FeedMode.following),
        ],
      );

      feedBlocTest(
        'does not inherit legacy following mode for a new account with no follows',
        setUp: () async {
          final videos = createTestVideos(3);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': FeedMode.following.name,
          });
          final sharedPreferences = await SharedPreferences.getInstance();

          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));

          savedModeBloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: sharedPreferences,
            userPubkey: 'b' * 64,
          );
        },
        build: () => savedModeBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.source.type,
            'source',
            VideoFeedSourceType.forYou,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.forYou,
              ),
        ],
        verify: (_) async {
          verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          );

          final sharedPreferences = await SharedPreferences.getInstance();
          expect(sharedPreferences.getString('selected_feed_mode'), isNull);
          expect(
            sharedPreferences.getString('selected_feed_mode_${'b' * 64}'),
            FeedMode.forYou.name,
          );
        },
      );

      feedBlocTest(
        'migrates legacy following mode for current account with follows',
        setUp: () async {
          final videos = createTestVideos(5);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': FeedMode.following.name,
          });
          final sharedPreferences = await SharedPreferences.getInstance();

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));

          savedModeBloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: sharedPreferences,
            userPubkey: 'a' * 64,
          );
        },
        build: () => savedModeBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.mode, 'mode', FeedMode.following),
        ],
        verify: (_) async {
          final sharedPreferences = await SharedPreferences.getInstance();
          expect(sharedPreferences.getString('selected_feed_mode'), isNull);
          expect(
            sharedPreferences.getString('selected_feed_mode_${'a' * 64}'),
            FeedMode.following.name,
          );
        },
      );

      feedBlocTest(
        'does not inherit legacy list mode for an authenticated account',
        setUp: () async {
          final videos = createTestVideos(3);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': 'list:list-a',
          });
          final sharedPreferences = await SharedPreferences.getInstance();

          when(
            () => mockCuratedListRepository.getListById('list-a'),
          ).thenReturn(createTestList());
          when(
            () => mockCuratedListRepository.getOrderedVideoIds(':list-a'),
          ).thenReturn(['video-a', 'video-b']);
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));

          savedModeBloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: sharedPreferences,
            userPubkey: 'c' * 64,
          );
        },
        build: () => savedModeBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.source.type,
            'source',
            VideoFeedSourceType.forYou,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.forYou,
              ),
        ],
        verify: (_) async {
          verifyNever(() => mockVideosRepository.getVideosForList(any()));

          final sharedPreferences = await SharedPreferences.getInstance();
          expect(sharedPreferences.getString('selected_feed_mode'), isNull);
          expect(
            sharedPreferences.getString('selected_feed_mode_${'c' * 64}'),
            FeedMode.forYou.name,
          );
        },
      );

      feedBlocTest(
        'restores persisted latest to New Videos',
        setUp: () async {
          final videos = createTestVideos(2);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': 'latest',
          });
          final sharedPreferences = await SharedPreferences.getInstance();

          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));

          savedModeBloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: sharedPreferences,
          );
        },
        build: () => savedModeBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.newVideos,
              )
              .having((s) => s.mode, 'mode', FeedMode.latest),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.newVideos,
              )
              .having((s) => s.mode, 'mode', FeedMode.latest),
        ],
        verify: (_) async {
          verify(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).called(1);

          final sharedPreferences = await SharedPreferences.getInstance();
          expect(
            sharedPreferences.getString('selected_feed_mode'),
            const VideoFeedSource.newVideos().persistenceValue,
          );
        },
      );

      test('automatic Classics graduates on a new Home start', () async {
        final viewer = 'a' * 64;
        // A global value from an older app install is not this viewer's choice.
        SharedPreferences.setMockInitialValues({
          legacyHomeFeedModeKey: FeedMode.forYou.name,
        });
        final prefs = await SharedPreferences.getInstance();
        await ClassicsWarmup.enroll(prefs, viewer);
        final warmup = ClassicsWarmup(prefs, viewer);
        for (var i = 0; i < 99; i++) {
          await warmup.recordView(
            i.toRadixString(16).padLeft(64, '0'),
          );
        }

        final videos = createTestVideos(2);
        final repository = _WarmupVideosRepository(videos);
        when(
          () => repository.getRecommendedVideos(
            userPubkey: viewer,
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((_) async => HomeFeedResult(videos: videos));

        Future<VideoFeedBloc> startHome({VideoFeedStarted? event}) async {
          final bloc = VideoFeedBloc(
            videosRepository: repository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: prefs,
            userPubkey: viewer,
            serveCachedHomeFeed: false,
          );
          addTearDown(bloc.close);
          final loaded = bloc.stream.firstWhere(
            (state) => state.status != VideoFeedStatus.loading,
          );
          bloc.add(event ?? const VideoFeedStarted());
          expect((await loaded).status, VideoFeedStatus.success);
          return bloc;
        }

        final first = await startHome();
        final modeKey = '${legacyHomeFeedModeKey}_$viewer';
        expect(first.state.mode, FeedMode.classic);
        expect(prefs.getString(modeKey), isNull);

        await warmup.recordView('f' * 64);
        expect(first.state.mode, FeedMode.classic);
        final next = await startHome();
        expect(next.state.mode, FeedMode.forYou);
        expect(prefs.getString(modeKey), isNull);

        await prefs.setString(modeKey, FeedMode.classic.name);
        final chosen = await startHome();
        expect(chosen.state.mode, FeedMode.classic);
        final forced = await startHome(
          event: const VideoFeedStarted(forceMode: true),
        );
        expect(forced.state.mode, FeedMode.forYou);
        expect(prefs.getString(modeKey), FeedMode.classic.name);
      });

      feedBlocTest(
        'restores persisted classic to Classics',
        setUp: () async {
          final videos = createTestVideos(2);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': 'classic',
          });
          final sharedPreferences = await SharedPreferences.getInstance();

          when(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));

          savedModeBloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: sharedPreferences,
          );
        },
        build: () => savedModeBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.classic,
              )
              .having((s) => s.mode, 'mode', FeedMode.classic),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.classic,
              )
              .having((s) => s.mode, 'mode', FeedMode.classic),
        ],
        verify: (_) async {
          verify(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).called(1);

          final sharedPreferences = await SharedPreferences.getInstance();
          expect(
            sharedPreferences.getString('selected_feed_mode'),
            const VideoFeedSource.classic().persistenceValue,
          );
        },
      );

      feedBlocTest(
        'restores saved subscribed list source when list exists',
        setUp: () async {
          final list = createTestList().copyWith(
            pubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            isPublic: true,
          );
          latestCuratedSnapshot = CuratedListSubscriptionSnapshot(
            lists: [list],
            isComplete: true,
          );
          when(() => mockCuratedListRepository.getSubscribedLists())
              .thenReturn(latestCuratedSnapshot.lists);
          final videos = createTestVideos(2);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': 'list:list-a',
          });
          final sharedPreferences = await SharedPreferences.getInstance();

          when(
            () => mockCuratedListRepository.getListById(list.authorScopedId),
          ).thenReturn(list);
          when(
            () => mockCuratedListRepository.getOrderedVideoIds(
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa:list-a',
            ),
          ).thenReturn(['video-a', 'video-b']);
          when(
            () => mockVideosRepository.getVideosForList(['video-a', 'video-b']),
          ).thenAnswer((_) async => videos);

          savedModeBloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: sharedPreferences,
          );
        },
        build: () => savedModeBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.subscribedList,
              )
              .having(
                (s) => s.source.listId,
                'listId',
                'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa:list-a',
              )
              .having((s) => s.feedContextTitle, 'title', 'Best Vines'),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.hasMore, 'hasMore', false)
              .having((s) => s.isSubscribedListSelected, 'is list', true),
        ],
        verify: (_) async {
          final preferences = await SharedPreferences.getInstance();
          expect(
            preferences.getString('selected_feed_mode'),
            'curated:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa:list-a',
          );
        },
      );

      feedBlocTest(
        'falls back to For You when saved subscribed list no longer exists',
        setUp: () async {
          final videos = createTestVideos(2);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': 'list:missing',
          });
          final sharedPreferences = await SharedPreferences.getInstance();

          when(
            () => mockCuratedListRepository.getListById('missing'),
          ).thenReturn(null);
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));

          savedModeBloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: sharedPreferences,
          );
        },
        build: () => savedModeBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.source.type,
            'source',
            VideoFeedSourceType.forYou,
          ),
          isA<VideoFeedBlocState>().having(
            (s) => s.status,
            'status',
            VideoFeedStatus.success,
          ),
        ],
      );

      feedBlocTest(
        'emits noFollowedUsers when following list is empty on startup',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => const HomeFeedResult(videos: []));
        },
        build: createBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          // _loadVideos emits success with empty videos
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            mode: FeedMode.following,
            hasMore: false,
          ),
          // _onStarted detects empty follows → noFollowedUsers CTA
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            mode: FeedMode.following,
            hasMore: false,
            error: VideoFeedError.noFollowedUsers,
          ),
        ],
      );

      feedBlocTest(
        'loads subscribed badge holders when there are no direct follows',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          final pager = _MockBadgeVideoPager();
          when(
            () => mockVideosRepository.createBadgeVideoPager(
              any(),
              hideSeen: true,
            ),
          ).thenReturn(pager);
          when(pager.loadMore).thenAnswer(
            (_) async => [createTestVideo('badge')],
          );
          when(() => pager.hasMore).thenReturn(false);
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          badgeAuthors: () async => ['badge-holder'],
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 1)
              .having((s) => s.error, 'error', isNull),
        ],
        verify: (_) => verify(
          () => mockVideosRepository.createBadgeVideoPager([
            'badge-holder',
          ], hideSeen: true),
        ).called(1),
      );

      feedBlocTest(
        'reloads Following when the account changes its badge subscriptions',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          final pager = _MockBadgeVideoPager();
          when(
            () => mockVideosRepository.createBadgeVideoPager(
              any(),
              hideSeen: true,
            ),
          ).thenReturn(pager);
          when(pager.loadMore).thenAnswer(
            (_) async => [createTestVideo('badge')],
          );
          when(() => pager.hasMore).thenReturn(false);
        },
        build: () {
          badgeSubscriptionChanges = StreamController<void>.broadcast();
          badgeAuthorLoads = 0;
          return VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            badgeAuthors: () async {
              badgeAuthorLoads++;
              return ['badge-holder'];
            },
            badgeSubscriptionChanges: badgeSubscriptionChanges.stream,
          );
        },
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await bloc.stream.firstWhere(
            (state) => state.status == VideoFeedStatus.success,
          );
          // Let _onStarted finish and subscribe before the change arrives.
          await pumpEventQueue();
          badgeSubscriptionChanges.add(null);
          await pumpEventQueue();
          await badgeSubscriptionChanges.close();
        },
        verify: (_) {
          expect(badgeAuthorLoads, 2);
          verify(
            () => mockVideosRepository.createBadgeVideoPager([
              'badge-holder',
            ], hideSeen: true),
          ).called(2);
        },
      );

      feedBlocTest(
        'pages a subscribed badge and direct follows through one merged pager',
        setUp: () {
          badgeAuthorLoads = 0;
          when(() => mockFollowRepository.followingPubkeys).thenReturn([
            'direct-follow',
          ]);
          final pager = _MockBadgeVideoPager();
          when(
            () => mockVideosRepository.createBadgeVideoPager(
              any(),
              hideSeen: true,
            ),
          ).thenReturn(pager);
          var pages = 0;
          when(pager.loadMore).thenAnswer((_) async {
            pages++;
            return [
              createTestVideo(
                pages == 1 ? 'first' : 'second',
                createdAt: 100 - pages,
              ),
            ];
          });
          when(() => pager.hasMore).thenAnswer((_) => pages < 2);
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          badgeAuthors: () async {
            badgeAuthorLoads++;
            return ['direct-follow', 'badge-holder'];
          },
        ),
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await bloc.stream.firstWhere(
            (state) => state.status == VideoFeedStatus.success,
          );
          bloc.add(const VideoFeedLoadMoreRequested());
        },
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.videos.length, 'first page', 1)
              .having((s) => s.hasMore, 'has more', true),
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'loading more',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.videos.length, 'both pages', 2)
              .having((s) => s.hasMore, 'exhausted', false),
        ],
        verify: (_) {
          expect(badgeAuthorLoads, 1);
          verify(
            () => mockVideosRepository.createBadgeVideoPager([
              'direct-follow',
              'direct-follow',
              'badge-holder',
            ], hideSeen: true),
          ).called(1);
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
        },
      );

      test(
        'starts direct-follow loading before badge resolution completes',
        () async {
          final holders = Completer<List<String>>();
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['direct']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: ['direct'],
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: [createTestVideo('direct')]),
          );
          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            badgeAuthors: () => holders.future,
          );
          addTearDown(() async {
            if (!holders.isCompleted) holders.complete([]);
            await bloc.close();
          });
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: ['direct'],
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
          final loaded = bloc.stream.firstWhere(
            (s) => s.status == VideoFeedStatus.success,
          );
          holders.complete([]);
          expect((await loaded).videos.single.id, 'direct');
        },
      );

      test(
        'badge subscriptions survive removal of the last direct follow',
        () async {
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['direct']);
          final pager = _MockBadgeVideoPager();
          when(
            () => mockVideosRepository.createBadgeVideoPager(
              any(),
              hideSeen: true,
            ),
          ).thenReturn(pager);
          when(
            pager.loadMore,
          ).thenAnswer((_) async => [createTestVideo('badge')]);
          when(() => pager.hasMore).thenReturn(false);
          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            badgeAuthors: () async => ['holder'],
          );
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          expect(bloc.state.videos.single.id, 'badge');
          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          bloc.add(const VideoFeedFollowingListChanged([]));
          await pumpEventQueue();
          expect(bloc.state.error, isNull);
          expect(bloc.state.videos.single.id, 'badge');
          verify(
            () => mockVideosRepository.createBadgeVideoPager([
              'holder',
            ], hideSeen: true),
          ).called(1);
        },
      );

      test(
        'an unused direct-follow failure is observed while badges load',
        () async {
          final holders = Completer<List<String>>();
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['direct']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: ['direct'],
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => throw Exception('unused direct request failed'),
          );
          final pager = _MockBadgeVideoPager();
          when(
            () => mockVideosRepository.createBadgeVideoPager(
              any(),
              hideSeen: true,
            ),
          ).thenReturn(pager);
          when(
            pager.loadMore,
          ).thenAnswer((_) async => [createTestVideo('badge')]);
          when(() => pager.hasMore).thenReturn(false);
          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            badgeAuthors: () => holders.future,
          );
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          final success = bloc.stream.firstWhere(
            (s) => s.status == VideoFeedStatus.success,
          );
          holders.complete(['holder']);
          expect((await success).videos.single.id, 'badge');
        },
      );

      test(
        'successful empty badge lookup retains server startup fast path',
        () async {
          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: <String>[],
              userPubkey: '2' * 64,
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: [createTestVideo('startup')]),
          );
          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            userPubkey: '2' * 64,
            badgeAuthors: () async => [],
          );
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: <String>[],
              userPubkey: '2' * 64,
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
          expect(bloc.state.videos.single.id, 'startup');
        },
      );

      group('badge lifecycle and refresh', () {
        test(
          'first badge subscription works without a published contact list',
          () async {
            when(() => mockFollowRepository.refreshFollowingForFeed())
                .thenAnswer((_) async => true);
            when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
            when(() => mockFollowRepository.isFollowingConfirmedByRelay)
                .thenReturn(false);
            final pager = _MockBadgeVideoPager();
            when(pager.loadMore)
                .thenAnswer((_) async => [createTestVideo('badge')]);
            when(() => pager.hasMore).thenReturn(false);
            when(
              () => mockVideosRepository.createBadgeVideoPager(
                any(),
                hideSeen: true,
              ),
            ).thenReturn(pager);
            final bloc = VideoFeedBloc(
              videosRepository: mockVideosRepository,
              followRepository: mockFollowRepository,
              curatedListRepository: mockCuratedListRepository,
              badgeAuthors: () async => ['2' * 64],
            );
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted(mode: FeedMode.following));
            await pumpEventQueue();
            expect(bloc.state.status, VideoFeedStatus.success);
            expect(bloc.state.videos.single.id, 'badge');
          },
        );

        test(
          'cold badge merge waits for the real follow repository snapshot',
          () async {
            final initialized = Completer<void>();
            var known = false;
            var authors = <String>[];
            when(() => mockFollowRepository.initialized)
                .thenAnswer((_) => initialized.future);
            when(() => mockFollowRepository.isFollowingConfirmedByRelay)
                .thenAnswer((_) => known);
            when(() => mockFollowRepository.followingPubkeys)
                .thenAnswer((_) => authors);
            final pager = _MockBadgeVideoPager();
            when(pager.loadMore)
                .thenAnswer((_) async => [createTestVideo('merged')]);
            when(() => pager.hasMore).thenReturn(false);
            when(
              () => mockVideosRepository.createBadgeVideoPager(
                any(),
                hideSeen: true,
              ),
            ).thenReturn(pager);
            final bloc = VideoFeedBloc(
              videosRepository: mockVideosRepository,
              followRepository: mockFollowRepository,
              curatedListRepository: mockCuratedListRepository,
              badgeAuthors: () async => ['2' * 64],
            );
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted(mode: FeedMode.following));
            await pumpEventQueue();
            verifyNever(
              () => mockVideosRepository.createBadgeVideoPager(
                any(),
                hideSeen: true,
              ),
            );
            authors = ['1' * 64];
            known = true;
            initialized.complete();
            await pumpEventQueue();
            verify(
              () => mockVideosRepository.createBadgeVideoPager([
                '1' * 64,
                '2' * 64,
              ], hideSeen: true),
            ).called(1);
            expect(bloc.state.videos.single.id, 'merged');
          },
        );

        test('close while mode persistence is pending never attaches badge listener', () async {
          final prefs = _MockSharedPreferences();
          final persisted = Completer<bool>();
          when(() => prefs.getString(any())).thenReturn(null);
          when(() => prefs.setString(any(), any()))
              .thenAnswer((_) => persisted.future);
          var listens = 0;
          final changes = StreamController<void>.broadcast(
            onListen: () => listens++,
          );
          addTearDown(changes.close);
          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            sharedPreferences: prefs,
            badgeSubscriptionChanges: changes.stream,
          );
          bloc.add(const VideoFeedStarted());
          await pumpEventQueue();
          final closed = bloc.close();
          persisted.complete(true);
          await closed;
          expect(listens, 0);
        });
        feedBlocTest(
          'late badge discovery preserves the current video and position',
          setUp: () {
            when(() => mockFollowRepository.followingPubkeys)
                .thenReturn(['direct']);
            when(
              () => mockVideosRepository.getHomeFeedVideos(
                authors: any(named: 'authors'),
                userPubkey: any(named: 'userPubkey'),
                cursor: any(named: 'cursor'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResult(videos: [createTestVideo('fresh')]),
            );
          },
          build: () => VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
          ),
          seed: () => VideoFeedBlocState(
            mode: FeedMode.following,
            status: VideoFeedStatus.success,
            videos: [
              createTestVideo('prior'),
              createTestVideo('watching'),
              createTestVideo('next'),
            ],
            currentIndex: 1,
          ),
          act: (bloc) => bloc.add(const VideoFeedBadgeSubscriptionsChanged()),
          verify: (bloc) {
            expect(bloc.state.videos[bloc.state.currentIndex].id, 'watching');
            expect(bloc.state.videos.map((v) => v.id), contains('fresh'));
          },
        );
        test(
          'empty badge page is not treated as having no followed sources',
          () async {
            final pager = _MockBadgeVideoPager();
            when(pager.loadMore).thenAnswer((_) async => []);
            when(() => pager.hasMore).thenReturn(false);
            when(
              () => mockVideosRepository.createBadgeVideoPager(
                any(),
                hideSeen: true,
              ),
            ).thenReturn(pager);
            final bloc = VideoFeedBloc(
              videosRepository: mockVideosRepository,
              followRepository: mockFollowRepository,
              curatedListRepository: mockCuratedListRepository,
              badgeAuthors: () async => ['holder'],
            );
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted(mode: FeedMode.following));
            await pumpEventQueue();
            expect(bloc.state.status, VideoFeedStatus.success);
            expect(bloc.state.videos, isEmpty);
            expect(bloc.state.error, isNull);
          },
        );
      });

      group('Following pager ownership', () {
        feedBlocTest(
          'badge subscription discovery leaves For You untouched',
          setUp: () {
            when(
              () => mockVideosRepository.getRecommendedVideos(
                limit: any(named: 'limit'),
                skipCache: any(named: 'skipCache'),
                userPubkey: any(named: 'userPubkey'),
                until: any(named: 'until'),
                revalidate: any(named: 'revalidate'),
                cursor: any(named: 'cursor'),
              ),
            ).thenAnswer(
              (_) async =>
                  HomeFeedResult(videos: [createTestVideo('unexpected')]),
            );
          },
          build: () => VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
          ),
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: [createTestVideo('for-you')],
          ),
          act: (bloc) => bloc.add(const VideoFeedBadgeSubscriptionsChanged()),
          expect: () => <VideoFeedBlocState>[],
          verify: (bloc) {
            expect(bloc.state.videos.single.id, 'for-you');
            verifyNever(
              () => mockVideosRepository.getRecommendedVideos(
                limit: any(named: 'limit'),
                skipCache: any(named: 'skipCache'),
                userPubkey: any(named: 'userPubkey'),
                until: any(named: 'until'),
                revalidate: any(named: 'revalidate'),
                cursor: any(named: 'cursor'),
              ),
            );
          },
        );

        feedBlocTest(
          'superseded cached-window page preserves continuation when reload fails',
          setUp: () {
            when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          },
          build: () {
            final oldHolders = Completer<Iterable<String>>();
            var reads = 0;
            return VideoFeedBloc(
              videosRepository: mockVideosRepository,
              followRepository: mockFollowRepository,
              curatedListRepository: mockCuratedListRepository,
              badgeAuthors: () {
                if (reads++ == 0) return oldHolders.future;
                oldHolders.complete([]);
                return Future.error(Exception('reload unavailable'));
              },
            );
          },
          seed: () => VideoFeedBlocState(
            mode: FeedMode.following,
            status: VideoFeedStatus.success,
            videos: [createTestVideo('cached')],
          ),
          act: (bloc) async {
            bloc.add(const VideoFeedLoadMoreRequested());
            await pumpEventQueue();
            bloc.add(const VideoFeedBadgeSubscriptionsChanged());
            await pumpEventQueue();
          },
          verify: (bloc) {
            expect(bloc.state.hasMore, isTrue);
            expect(bloc.state.isLoadingMore, isFalse);
            expect(bloc.state.videos.single.id, 'cached');
          },
        );

        for (final hasBadgeLoader in [false, true]) {
          feedBlocTest(
            'badge cursor without a live snapshot never creates a pager or calls home, loader $hasBadgeLoader',
            build: () => VideoFeedBloc(
              videosRepository: mockVideosRepository,
              followRepository: mockFollowRepository,
              curatedListRepository: mockCuratedListRepository,
              badgeAuthors: hasBadgeLoader ? () async => ['2' * 64] : null,
            ),
            seed: () => VideoFeedBlocState(
              mode: FeedMode.following,
              status: VideoFeedStatus.success,
              videos: [createTestVideo('cached-badge')],
              paginationCursor: 'badge-following',
            ),
            act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
            expect: () => [
              isA<VideoFeedBlocState>().having(
                (s) => s.isLoadingMore,
                'loading more',
                true,
              ),
              isA<VideoFeedBlocState>()
                  .having(
                    (s) => s.videos.single.id,
                    'preserved video',
                    'cached-badge',
                  )
                  .having((s) => s.isLoadingMore, 'loading more', false)
                  .having((s) => s.hasMore, 'no live continuation', false)
                  .having((s) => s.paginationCursor, 'cursor cleared', isNull),
            ],
            verify: (_) {
              verifyNever(
                () => mockVideosRepository.createBadgeVideoPager(
                  any(),
                  hideSeen: true,
                ),
              );
              verifyNever(
                () => mockVideosRepository.getHomeFeedVideos(
                  authors: any(named: 'authors'),
                  userPubkey: any(named: 'userPubkey'),
                  cursor: any(named: 'cursor'),
                ),
              );
            },
          );
        }
        for (final successor in ['badge', 'direct']) {
          for (final obsoleteFailure in [false, true]) {
            test(
              'cursor page during silent refresh cannot replace $successor successor, old failure $obsoleteFailure',
              () async {
                final refreshHolders = Completer<Iterable<String>>();
                final oldPage = Completer<List<VideoEvent>>();
                final oldPager = _MockBadgeVideoPager();
                final newPager = _MockBadgeVideoPager();
                var holderReads = 0;
                var oldPages = 0;
                var newPages = 0;
                final homeCursors = <String?>[];
                when(() => mockFollowRepository.followingPubkeys)
                    .thenReturn(['1' * 64]);
                when(
                  () => mockVideosRepository.getHomeFeedVideos(
                    authors: any(named: 'authors'),
                    userPubkey: any(named: 'userPubkey'),
                    cursor: any(named: 'cursor'),
                  ),
                ).thenAnswer((call) async {
                  final cursor = call.namedArguments[#cursor] as String?;
                  homeCursors.add(cursor);
                  return HomeFeedResult(
                    videos: [
                      createTestVideo(
                        cursor == null ? 'direct-first' : 'direct-second',
                      ),
                    ],
                    hasMore: cursor == null,
                    paginationCursor: cursor == null ? '25' : null,
                  );
                });
                when(
                  () => mockVideosRepository.createBadgeVideoPager(
                    any(),
                    hideSeen: true,
                  ),
                ).thenAnswer(
                  (call) =>
                      (call.positionalArguments.single as Iterable<String>)
                          .contains('2' * 64)
                      ? newPager
                      : oldPager,
                );
                when(oldPager.loadMore).thenAnswer((_) {
                  oldPages++;
                  return switch (oldPages) {
                    1 => Future.value([createTestVideo('old-first')]),
                    2 => oldPage.future,
                    _ => Future.value([createTestVideo('wrong-old-third')]),
                  };
                });
                when(() => oldPager.hasMore).thenReturn(true);
                when(newPager.loadMore).thenAnswer(
                  (_) async => [
                    createTestVideo(
                      ++newPages == 1 ? 'new-first' : 'new-second',
                    ),
                  ],
                );
                when(() => newPager.hasMore).thenAnswer((_) => newPages < 2);
                final bloc = VideoFeedBloc(
                  videosRepository: mockVideosRepository,
                  followRepository: mockFollowRepository,
                  curatedListRepository: mockCuratedListRepository,
                  badgeAuthors: () => holderReads++ == 0
                      ? Future.value(['3' * 64])
                      : refreshHolders.future,
                );
                addTearDown(bloc.close);
                bloc.add(const VideoFeedStarted(mode: FeedMode.following));
                await pumpEventQueue();
                expect(bloc.state.videos.single.id, 'old-first');
                bloc.add(const VideoFeedBadgeSubscriptionsChanged());
                await pumpEventQueue();
                expect(bloc.state.status, VideoFeedStatus.success);
                bloc.add(const VideoFeedLoadMoreRequested());
                await pumpEventQueue();
                expect(oldPages, 2);
                refreshHolders.complete(successor == 'badge' ? ['2' * 64] : []);
                await pumpEventQueue();
                expect(
                  bloc.state.videos.map((video) => video.id),
                  [
                    'old-first',
                    if (successor == 'badge') 'new-first' else 'direct-first',
                  ],
                );
                if (obsoleteFailure) {
                  oldPage.completeError(Exception('obsolete cursor page'));
                } else {
                  oldPage.complete([createTestVideo('obsolete-second')]);
                }
                await pumpEventQueue();
                bloc.add(const VideoFeedLoadMoreRequested());
                await pumpEventQueue();
                expect(
                  {
                    'visibleIds': bloc.state.videos.map((v) => v.id).toList(),
                    'oldPages': oldPages,
                    'error': bloc.state.error,
                    'opaqueTokenSentHome': homeCursors.contains(
                      'badge-following',
                    ),
                  },
                  {
                    'visibleIds': successor == 'badge'
                        ? ['old-first', 'new-first', 'new-second']
                        : ['old-first', 'direct-first', 'direct-second'],
                    'oldPages': 2,
                    'error': null,
                    'opaqueTokenSentHome': false,
                  },
                );
              },
            );
          }
        }

        for (final fallback in ['empty subscriptions', 'pager failure']) {
          test(
            'visible badge cursor stays on its snapshot while $fallback direct replacement is pending',
            () async {
              final directReplacement = Completer<HomeFeedResult>();
              final oldPager = _MockBadgeVideoPager();
              final failingPager = _MockBadgeVideoPager();
              var holderReads = 0;
              var oldPages = 0;
              var directFirstPages = 0;
              final homeCursors = <String?>[];
              when(() => mockFollowRepository.followingPubkeys)
                  .thenReturn(['1' * 64]);
              when(
                () => mockVideosRepository.getHomeFeedVideos(
                  authors: any(named: 'authors'),
                  userPubkey: any(named: 'userPubkey'),
                  cursor: any(named: 'cursor'),
                ),
              ).thenAnswer((call) {
                final cursor = call.namedArguments[#cursor] as String?;
                homeCursors.add(cursor);
                if (cursor != null) int.parse(cursor);
                if (cursor == null && ++directFirstPages == 2) {
                  return directReplacement.future;
                }
                return Future.value(
                  HomeFeedResult(
                    videos: [
                      createTestVideo(
                        cursor == null ? 'unused-prefetch' : 'direct-second',
                      ),
                    ],
                    hasMore: false,
                  ),
                );
              });
              when(
                () => mockVideosRepository.createBadgeVideoPager(
                  any(),
                  hideSeen: true,
                ),
              ).thenAnswer(
                (call) =>
                    (call.positionalArguments.single as Iterable<String>)
                        .contains('2' * 64)
                    ? failingPager
                    : oldPager,
              );
              when(oldPager.loadMore).thenAnswer(
                (_) async => [
                  createTestVideo(++oldPages == 1 ? 'old-first' : 'old-second'),
                ],
              );
              when(() => oldPager.hasMore).thenReturn(true);
              when(failingPager.loadMore)
                  .thenThrow(Exception('replacement badge page failed'));
              final bloc = VideoFeedBloc(
                videosRepository: mockVideosRepository,
                followRepository: mockFollowRepository,
                curatedListRepository: mockCuratedListRepository,
                badgeAuthors: () async => holderReads++ == 0
                    ? ['3' * 64]
                    : fallback == 'pager failure'
                    ? ['2' * 64]
                    : [],
              );
              addTearDown(bloc.close);
              bloc.add(const VideoFeedStarted(mode: FeedMode.following));
              await pumpEventQueue();
              bloc.add(const VideoFeedBadgeSubscriptionsChanged());
              await pumpEventQueue();
              expect(bloc.state.videos.single.id, 'old-first');
              bloc.add(const VideoFeedLoadMoreRequested());
              await pumpEventQueue();
              final duringReplacement = {
                'visibleIds': bloc.state.videos.map((v) => v.id).toList(),
                'error': bloc.state.error,
                'opaqueTokenSentHome': homeCursors.contains('badge-following'),
              };
              directReplacement.complete(
                HomeFeedResult(
                  videos: [createTestVideo('direct-first')],
                  hasMore: true,
                  paginationCursor: '25',
                ),
              );
              await pumpEventQueue();
              bloc.add(const VideoFeedLoadMoreRequested());
              await pumpEventQueue();
              expect(duringReplacement, {
                'visibleIds': ['old-first', 'old-second'],
                'error': null,
                'opaqueTokenSentHome': false,
              });
              expect(bloc.state.videos.map((v) => v.id), [
                'old-first',
                'old-second',
                'direct-first',
                'direct-second',
              ]);
              expect(homeCursors.whereType<String>(), ['25']);
            },
          );
        }
        for (final oldOutcome in [
          'holder failure',
          'holder success',
          'page failure',
          'page success',
        ]) {
          for (final newPagePending in [false, true]) {
            test(
              'obsolete $oldOutcome cannot replace the current badge pager, new page pending $newPagePending',
              () async {
                final oldHolders = Completer<Iterable<String>>();
                final oldPage = Completer<List<VideoEvent>>();
                final newFirstPage = Completer<List<VideoEvent>>();
                final oldPager = _MockBadgeVideoPager();
                final newPager = _MockBadgeVideoPager();
                var holderReads = 0;
                var newPages = 0;
                var oldPages = 0;
                final homeCursors = <String?>[];
                when(() => mockFollowRepository.followingPubkeys)
                    .thenReturn(['1' * 64]);
                when(
                  () => mockVideosRepository.getHomeFeedVideos(
                    authors: any(named: 'authors'),
                    userPubkey: any(named: 'userPubkey'),
                    cursor: any(named: 'cursor'),
                  ),
                ).thenAnswer((call) async {
                  final cursor = call.namedArguments[#cursor] as String?;
                  homeCursors.add(cursor);
                  return HomeFeedResult(
                    videos: [
                      createTestVideo(
                        cursor == null ? 'direct' : 'wrong-home-page',
                      ),
                    ],
                    hasMore: false,
                  );
                });
                when(
                  () => mockVideosRepository.createBadgeVideoPager(
                    any(),
                    hideSeen: true,
                  ),
                ).thenAnswer((call) {
                  final authors =
                      call.positionalArguments.single as Iterable<String>;
                  return authors.contains('2' * 64) ? newPager : oldPager;
                });
                when(newPager.loadMore).thenAnswer((_) {
                  newPages++;
                  return newPages == 1 && newPagePending
                      ? newFirstPage.future
                      : Future.value([
                          createTestVideo(
                            newPages == 1 ? 'new-first' : 'new-second',
                          ),
                        ]);
                });
                when(() => newPager.hasMore).thenAnswer((_) => newPages < 2);
                when(oldPager.loadMore).thenAnswer(
                  (_) => oldOutcome.startsWith('page')
                      ? oldPage.future
                      : Future.value([
                          createTestVideo(
                            ++oldPages == 1 ? 'old-first' : 'old-second',
                          ),
                        ]),
                );
                when(() => oldPager.hasMore).thenReturn(true);
                final bloc = VideoFeedBloc(
                  videosRepository: mockVideosRepository,
                  followRepository: mockFollowRepository,
                  curatedListRepository: mockCuratedListRepository,
                  badgeAuthors: () => holderReads++ == 0
                      ? oldOutcome.startsWith('page')
                            ? Future.value(['3' * 64])
                            : oldHolders.future
                      : Future.value(['2' * 64]),
                );
                addTearDown(bloc.close);
                bloc.add(const VideoFeedStarted(mode: FeedMode.following));
                await pumpEventQueue();
                bloc.add(const VideoFeedBadgeSubscriptionsChanged());
                await pumpEventQueue();
                if (newPagePending) {
                  expect(bloc.state.isLoading, isTrue);
                } else {
                  expect(bloc.state.videos.map((v) => v.id), ['new-first']);
                  expect(bloc.state.paginationCursor, 'badge-following');
                }
                switch (oldOutcome) {
                  case 'holder failure':
                    oldHolders.completeError(
                      Exception('obsolete holder read failed'),
                    );
                  case 'holder success':
                    oldHolders.complete(['3' * 64]);
                  case 'page failure':
                    oldPage.completeError(Exception('obsolete pager failed'));
                  case 'page success':
                    oldPage.complete([createTestVideo('old-first')]);
                }
                await pumpEventQueue();
                if (newPagePending) {
                  newFirstPage.complete([createTestVideo('new-first')]);
                  await pumpEventQueue();
                }
                expect(bloc.state.videos.map((v) => v.id), ['new-first']);
                expect(bloc.state.paginationCursor, 'badge-following');
                bloc.add(const VideoFeedLoadMoreRequested());
                await pumpEventQueue();
                expect(
                  {
                    'visibleIds': bloc.state.videos.map((v) => v.id).toList(),
                    'newPagerPages': newPages,
                    'opaqueTokenSentHome': homeCursors.contains(
                      'badge-following',
                    ),
                  },
                  {
                    'visibleIds': ['new-first', 'new-second'],
                    'newPagerPages': 2,
                    'opaqueTokenSentHome': false,
                  },
                );
              },
            );
          }
        }
      });

      group('badge session cache', () {
        setUpAll(() => registerFallbackValue(nostr.Filter()));
        late _MockBadgeNostrClient client;
        late BadgeRepository badges;

        setUp(() async {
          SharedPreferences.setMockInitialValues({});
          client = _MockBadgeNostrClient();
          badges = BadgeRepository(
            createAccountState: AccountStateRepository.new,
            signer: () => nostr.LocalNostrSigner('1' * 64),
            nostrClient: client,
            sharedPreferences: await SharedPreferences.getInstance(),
            currentPubkey: () => '2' * 64,
            signEvent: ({
              required kind,
              required content,
              required tags,
              createdAt,
            }) async => null,
          );
        });

        tearDown(() => badges.dispose());

        void stubEmptySubscriptions() {
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenAnswer(
            (_) async =>
                (events: <nostr.Event>[], timedOut: false, noRelays: false),
          );
        }

        void stubDirectFeed() {
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: [createTestVideo('direct')]),
          );
        }

        VideoFeedBloc badgeBloc({
          Duration timeout = const Duration(seconds: 10),
          Duration Function()? readTimeout,
        }) => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          userPubkey: '2' * 64,
          badgeAuthors: () async => (await badges.loadSubscribedHolders(
            timeout: readTimeout?.call() ?? timeout,
          )).toList(),
          badgeSubscriptionChanges: badges.subscriptionChanges,
        );

        for (final hasLocalFollows in [false, true]) {
          test('verified empty session displays the first page before '
              'revalidation with local follows $hasLocalFollows', () async {
            when(
              () => mockFollowRepository.followingPubkeys,
            ).thenReturn(hasLocalFollows ? ['1' * 64] : []);
            stubEmptySubscriptions();
            stubDirectFeed();
            await badges.loadSubscribedHolders();
            final pending =
                Completer<
                  ({List<nostr.Event> events, bool timedOut, bool noRelays})
                >();
            when(
              () => client.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
                acceptRelayClosedWhenOthersAnswered: true,
              ),
            ).thenAnswer((_) => pending.future);
            final bloc = badgeBloc();
            bloc.add(const VideoFeedStarted(mode: FeedMode.following));
            await pumpEventQueue();
            final firstDisplay = bloc.state;
            pending.complete((
              events: <nostr.Event>[],
              timedOut: false,
              noRelays: false,
            ));
            await pumpEventQueue();
            await bloc.close();
            expect(firstDisplay.status, VideoFeedStatus.success);
            expect(firstDisplay.videos.single.id, 'direct');
          });
        }

        test(
          'first unknown subscription state still waits before display',
          () async {
            stubDirectFeed();
            when(
              () => mockFollowRepository.followingPubkeys,
            ).thenReturn(['1' * 64]);
            final pending =
                Completer<
                  ({List<nostr.Event> events, bool timedOut, bool noRelays})
                >();
            when(
              () => client.queryEventsDetailed(
                any(),
                requireAllRelaysSettled: true,
                acceptRelayClosedWhenOthersAnswered: true,
              ),
            ).thenAnswer((_) => pending.future);
            final bloc = badgeBloc();
            bloc.add(const VideoFeedStarted(mode: FeedMode.following));
            await pumpEventQueue();
            final beforeVerification = bloc.state;
            pending.complete((
              events: <nostr.Event>[],
              timedOut: false,
              noRelays: false,
            ));
            await pumpEventQueue();
            final afterVerification = bloc.state;
            await bloc.close();
            expect(beforeVerification.isLoading, isTrue);
            expect(beforeVerification.videos, isEmpty);
            expect(afterVerification.status, VideoFeedStatus.success);
            expect(afterVerification.videos.single.id, 'direct');
          },
        );
        for (final (beforeHomeCompletes, timedOut, authNudge, unknown) in [
          (false, false, false, false),
          (true, false, false, false),
          (false, true, false, false),
          (false, false, true, false),
          (false, true, false, true),
        ]) {
          test(
            'new subscription appears during startup: pending home '
            '$beforeHomeCompletes, timed-out revalidation $timedOut, auth nudge $authNudge, unknown $unknown',
            () async {
              StreamController<AuthState>? authChanges;
              if (authNudge) {
                authChanges = StreamController<AuthState>.broadcast();
                addTearDown(authChanges.close);
                final auth = _MockBadgeAuthService();
                when(() => auth.currentPublicKeyHex).thenReturn('2' * 64);
                when(() => auth.authStateStream)
                    .thenAnswer((_) => authChanges!.stream);
                final blocklist = _MockBadgeBlocklist();
                when(() => blocklist.shouldFilterFromFeeds(any()))
                    .thenReturn(false);
                final container = ProviderContainer(
                  overrides: [
                    badgeCatalogueApiClientProvider.overrideWithValue(
                      _MockBadgeFunnelcakeClient(),
                    ),
                    authServiceProvider.overrideWithValue(auth),
                    nostrServiceProvider.overrideWithValue(client),
                    contentBlocklistRepositoryProvider.overrideWithValue(
                      blocklist,
                    ),
                    currentEnvironmentProvider.overrideWithValue(
                      EnvironmentConfig.production,
                    ),
                    sharedPreferencesProvider.overrideWithValue(
                      await SharedPreferences.getInstance(),
                    ),
                  ],
                );
                addTearDown(container.dispose);
                await badges.dispose();
                badges = container.read(badgeRepositoryProvider);
              }
              stubEmptySubscriptions();
              if (!authNudge && !unknown) await badges.loadSubscribedHolders();
              when(() => mockFollowRepository.followingPubkeys)
                  .thenReturn(['1' * 64]);
              final home = Completer<HomeFeedResult>();
              when(
                () => mockVideosRepository.getHomeFeedVideos(
                  authors: any(named: 'authors'),
                  userPubkey: any(named: 'userPubkey'),
                  cursor: any(named: 'cursor'),
                ),
              ).thenAnswer((_) => home.future);
              final coordinate = '30009:${'3' * 64}:daily';
              nostr.Event event(
                String id,
                String author,
                int kind,
                List<List<String>> tags,
              ) => nostr.Event.fromJson({
                'id': id,
                'pubkey': author,
                'kind': kind,
                'created_at': 1000,
                'content': '',
                'tags': tags,
                'sig': '',
              });
              final subscription = event(
                '4' * 64,
                '2' * 64,
                nostr.EventKind.appSpecificData,
                [
                  ['d', 'divine.badge_subscriptions'],
                  ['a', coordinate],
                ],
              );
              final pending =
                  Completer<
                    ({List<nostr.Event> events, bool timedOut, bool noRelays})
                  >();
              var queries = 0;
              when(
                () => client.queryEventsDetailed(
                  any(),
                  requireAllRelaysSettled: true,
                  acceptRelayClosedWhenOthersAnswered: true,
                ),
              ).thenAnswer(
                (_) => queries++ == 0
                    ? pending.future
                    : Future.value((
                        events: timedOut ? <nostr.Event>[] : [subscription],
                        timedOut: false,
                        noRelays: false,
                      )),
              );
              when(
                () =>
                    client.readAllEvents(any(), timeout: any(named: 'timeout')),
              ).thenAnswer((call) async {
                final filter = call.positionalArguments.single as nostr.Filter;
                return nostr.PagedQueryResult(
                  events: switch (filter.kinds?.single) {
                    nostr.EventKind.badgeAward => [
                      event('5' * 64, '3' * 64, nostr.EventKind.badgeAward, [
                        ['a', coordinate],
                        ['p', '6' * 64],
                      ]),
                    ],
                    nostr.EventKind.profileBadges => [
                      event('7' * 64, '6' * 64, nostr.EventKind.profileBadges, [
                        ['a', coordinate],
                        ['e', '5' * 64],
                      ]),
                    ],
                    _ => <nostr.Event>[],
                  },
                  isComplete: true,
                  pages: 1,
                );
              });
              final pager = _MockBadgeVideoPager();
              when(
                () => mockVideosRepository.createBadgeVideoPager(
                  any(),
                  hideSeen: true,
                ),
              ).thenReturn(pager);
              when(pager.loadMore)
                  .thenAnswer((_) async => [createTestVideo('badge')]);
              when(() => pager.hasMore).thenReturn(false);
              var holderLoads = 0;
              final bloc = badgeBloc(
                readTimeout: () => timedOut && holderLoads++ == 0
                    ? Duration.zero
                    : const Duration(seconds: 10),
              );
              bloc.add(const VideoFeedStarted(mode: FeedMode.following));
              await pumpEventQueue();
              if (authNudge) {
                authChanges!.add(AuthState.authenticated);
                await pumpEventQueue();
              }
              if (!beforeHomeCompletes) {
                home.complete(
                  HomeFeedResult(videos: [createTestVideo('direct')]),
                );
                await pumpEventQueue();
                if (authNudge) {
                  expect(bloc.state.isLoading, isTrue);
                  expect(bloc.state.videos, isEmpty);
                } else {
                  expect(bloc.state.videos.single.id, 'direct');
                }
              }
              pending.complete((
                events: [subscription],
                timedOut: false,
                noRelays: false,
              ));
              await pumpEventQueue();
              if (beforeHomeCompletes) {
                home.complete(
                  HomeFeedResult(videos: [createTestVideo('obsolete-direct')]),
                );
                await pumpEventQueue();
              }
              final finalState = bloc.state;
              await bloc.close();
              expect(finalState.status, VideoFeedStatus.success);
              expect(
                finalState.videos.map((v) => v.id),
                beforeHomeCompletes || authNudge
                    ? ['badge']
                    : ['direct', 'badge'],
              );
              expect(queries, authNudge ? 1 : 2);
            },
          );
        }

        test('failed revalidation retains content but a fresh no-follow load fails closed', () async {
          stubEmptySubscriptions();
          stubDirectFeed();
          await badges.loadSubscribedHolders();
          final pending =
              Completer<
                ({List<nostr.Event> events, bool timedOut, bool noRelays})
              >();
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenAnswer((_) => pending.future);
          final first = badgeBloc();
          first.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          pending.completeError(
            const BadgeReadIncompleteException('relay unavailable'),
          );
          await pumpEventQueue();
          expect(first.state.videos.single.id, 'direct');
          await first.close();
          clearInteractions(mockVideosRepository);
          when(
            () => client.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              acceptRelayClosedWhenOthersAnswered: true,
            ),
          ).thenThrow(const BadgeReadIncompleteException('still unavailable'));
          final fresh = badgeBloc();
          fresh.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          final afterFailure = fresh.state;
          await fresh.close();
          expect(afterFailure.status, VideoFeedStatus.failure);
          verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          );
        });
      });

      for (final failVideos in [false, true]) {
        feedBlocTest(
          'shows retryable failure without direct follows when '
          '${failVideos ? 'badge videos' : 'badge holders'} fail',
          setUp: () {
            when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
            when(
              () => mockVideosRepository.getHomeFeedVideos(
                authors: any(named: 'authors'),
                userPubkey: any(named: 'userPubkey'),
                cursor: any(named: 'cursor'),
              ),
            ).thenAnswer(
              (_) async =>
                  HomeFeedResult(videos: [createTestVideo('wrong-fallback')]),
            );
            final pager = _MockBadgeVideoPager();
            when(
              () => mockVideosRepository.createBadgeVideoPager(
                any(),
                hideSeen: true,
              ),
            ).thenReturn(pager);
            when(pager.loadMore).thenThrow(StateError('unavailable'));
          },
          build: () => VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            badgeAuthors: () async {
              if (!failVideos) throw StateError('unavailable');
              return [
                '0000000000000000000000000000000000000000000000000000000000000065',
              ];
            },
          ),
          act: (bloc) =>
              bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
          expect: () => [
            const VideoFeedBlocState(mode: FeedMode.following),
            isA<VideoFeedBlocState>().having(
              (s) => s.status,
              'status',
              VideoFeedStatus.failure,
            ),
          ],
          verify: (_) => verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          ),
        );
      }

      feedBlocTest(
        'shows direct follows when badge subscriptions cannot be resolved',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn([
            'direct-follow',
          ]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: ['direct-follow'],
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: [createTestVideo('follow')]),
          );
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          badgeAuthors: () async =>
              throw StateError('Badge holders could not be fully loaded'),
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.map((v) => v.id), 'videos', [
                'follow',
              ]),
        ],
        verify: (_) => verifyNever(
          () => mockVideosRepository.createBadgeVideoPager(
            any(),
            hideSeen: true,
          ),
        ),
      );

      feedBlocTest(
        'shows direct follows when badge holder videos are unavailable',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn([
            'direct-follow',
          ]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: ['direct-follow'],
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: [createTestVideo('follow')]),
          );
          final pager = _MockBadgeVideoPager();
          when(
            () => mockVideosRepository.createBadgeVideoPager(
              any(),
              hideSeen: true,
            ),
          ).thenReturn(pager);
          when(pager.loadMore).thenThrow(Exception('by-authors unavailable'));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          badgeAuthors: () async => ['badge-holder'],
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.map((v) => v.id), 'videos', [
                'follow',
              ]),
        ],
      );

      test(
        'continues direct-follow cursors after holder resolution fails',
        () async {
          const follow =
              '1111111111111111111111111111111111111111111111111111111111111111';
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn([follow]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: [follow],
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            return HomeFeedResult(
              videos: [
                createTestVideo(
                  cursor == null ? 'first-follow' : 'next-follow',
                ),
              ],
              paginationCursor: cursor == null ? '1791995000' : null,
              hasMore: cursor == null,
            );
          });
          var holderLoads = 0;
          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            badgeAuthors: () async {
              holderLoads++;
              throw Exception('controlled holder read failure');
            },
          );
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          expect(bloc.state.paginationCursor, '1791995000');
          expect(bloc.state.hasMore, isTrue);
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(bloc.state.videos.map((video) => video.id), [
            'first-follow',
            'next-follow',
          ]);
          expect(bloc.state.hasMore, isFalse);
          expect(holderLoads, 1);
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: [follow],
              cursor: '1791995000',
            ),
          ).called(1);
        },
      );

      test(
        'keeps direct-follow pagination after the badge pager fails',
        () async {
          const follow =
              '1111111111111111111111111111111111111111111111111111111111111111';
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn([follow]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: [follow],
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            return HomeFeedResult(
              videos: [
                createTestVideo(
                  cursor == null ? 'first-follow' : 'next-follow',
                ),
              ],
              paginationCursor: cursor == null ? '1791995000' : null,
              hasMore: cursor == null,
            );
          });
          final pager = _MockBadgeVideoPager();
          when(
            () => mockVideosRepository.createBadgeVideoPager(
              any(),
              hideSeen: true,
            ),
          ).thenReturn(pager);
          when(pager.loadMore).thenThrow(Exception('badge page failed'));
          var holderLoads = 0;
          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            badgeAuthors: () async {
              holderLoads++;
              return ['badge-holder'];
            },
          );
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          expect(bloc.state.paginationCursor, '1791995000');
          expect(bloc.state.hasMore, isTrue);
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(bloc.state.videos.map((video) => video.id), [
            'first-follow',
            'next-follow',
          ]);
          expect(bloc.state.hasMore, isFalse);
          expect(holderLoads, 1);
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: [follow],
              cursor: '1791995000',
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'does not emit noFollowedUsers for forYou when following list is empty',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => const HomeFeedResult(videos: []));
        },
        build: createBloc,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          const VideoFeedBlocState(),
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            hasMore: false,
          ),
        ],
      );

      feedBlocTest(
        'emits [loading, failure] when repository throws',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenThrow(Exception('Network error'));
        },
        build: createBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          const VideoFeedBlocState(
            status: VideoFeedStatus.failure,
            mode: FeedMode.following,
            error: VideoFeedError.loadFailed,
          ),
        ],
      );

      feedBlocTest(
        'keeps hasMore true when fewer than page size returned',
        setUp: () {
          final videos = createTestVideos(3); // Less than 5 (page size)

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: videos,
              paginationCursor: 'next-page',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 3)
              .having((s) => s.hasMore, 'hasMore', true),
        ],
      );

      feedBlocTest(
        'sets hasMore to false when empty list returned',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => const HomeFeedResult(videos: []));
        },
        build: createBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos, 'videos', isEmpty)
              .having((s) => s.hasMore, 'hasMore', false),
        ],
      );

      feedBlocTest(
        'does not await initialized before calling repository',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          userPubkey: 'user-pubkey',
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        verify: (_) {
          // Repository is called with empty authors (follow list
          // not yet initialized) — the fast path relies on
          // userPubkey to hit Funnelcake directly.
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: [],
              videoRefs: any(named: 'videoRefs'),
              userPubkey: 'user-pubkey',
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'refreshes following feed when follow repo initializes after initial load',
        // Regression test for: Following and For You show identical content
        // when the Funnelcake /feed endpoint returns stale/popular-fallback
        // content because FollowRepository.initialize() has not finished yet.
        //
        // Before the fix: the first followingStream replay was always ignored,
        // so no corrective refresh ever fired.
        //
        // After the fix: the first replay is processed when it differs from
        // the follow list used for the initial fetch, so the post-initialize()
        // emission triggers _onFollowingListChanged and does a skipCache
        // refresh with the real follow list.
        setUp: () {
          final popularVideos = createTestVideos(5, idPrefix: 'popular');
          final followingVideos = createTestVideos(5, idPrefix: 'following');

          when(() => mockFollowRepository.followingPubkeys).thenReturn([]);

          // Both calls (initial load + corrective refresh) share the same
          // signature; distinguish by call order via a counter.
          var callCount = 0;
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async {
            callCount++;
            return callCount == 1
                ? HomeFeedResult(videos: popularVideos)
                : HomeFeedResult(videos: followingVideos);
          });
        },
        build: createBloc,
        act: (bloc) async {
          final followingSubscribed = Completer<void>();
          followingController.onListen = () {
            if (!followingSubscribed.isCompleted) {
              followingSubscribed.complete();
            }
          };
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await followingSubscribed.future.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('bloc never subscribed to the follow stream'),
          );
          expect(bloc.state.status, VideoFeedStatus.success);
          expect(bloc.state.videos.first.id, startsWith('popular'));
          final refreshed = bloc.stream.firstWhere(
            (state) =>
                state.videos.isNotEmpty &&
                state.videos.first.id.startsWith('following'),
          );
          // Simulate FollowRepository.initialize() completing and emitting
          // the real follow list. Because this first replay differs from the
          // list used for the initial fetch, it is NOT ignored.
          followingController.add(['author1', 'author2']);
          await refreshed.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('corrective refresh never ran'),
          );
        },
        expect: () => [
          // 1. Loading state
          const VideoFeedBlocState(mode: FeedMode.following),
          // 2. Initial load succeeds with popular/fallback content
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 5)
              .having(
                (s) => s.videos.first.id,
                'first video id',
                startsWith('popular'),
              ),
          // 3. Silent refresh replaces with real following content
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 5)
              .having(
                (s) => s.videos.first.id,
                'first video id',
                startsWith('following'),
              ),
        ],
        verify: (_) {
          // getHomeFeedVideos must be called twice: once for the initial load
          // (empty authors) and once for the corrective refresh (real authors).
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(2);
        },
      );

      late Completer<void> cachedFollowingSubscribed;

      feedBlocTest(
        'does not refresh twice when cached follows replay before initialize finishes',
        setUp: () {
          cachedFollowingSubscribed = Completer<void>();
          final replayingFollowing = BehaviorSubject<List<String>>.seeded(
            ['author1', 'author2'],
            onListen: () {
              if (!cachedFollowingSubscribed.isCompleted) {
                cachedFollowingSubscribed.complete();
              }
            },
          );
          addTearDown(replayingFollowing.close);

          final followingVideos = createTestVideos(5, idPrefix: 'following');

          when(
            () => mockFollowRepository.followingStream,
          ).thenAnswer((_) => replayingFollowing.stream);
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['author1', 'author2']);

          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: followingVideos));
        },
        build: createBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await cachedFollowingSubscribed.future.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('bloc never subscribed to the follow stream'),
          );
          await pumpEventQueue();
        },
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 5)
              .having(
                (s) => s.videos.first.id,
                'first video id',
                startsWith('following'),
              ),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: ['author1', 'author2'],
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
        },
      );

      test(
        'abandons the telemetry session when a source load becomes stale',
        () async {
          final followingVideos = createTestVideos(2, idPrefix: 'following');
          final newVideos = createTestVideos(2, idPrefix: 'new');
          final followingResult = Completer<HomeFeedResult>();
          final newVideosResult = Completer<HomeFeedResult>();

          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['pubkey']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) => followingResult.future);
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) => newVideosResult.future);

          final feedTracker = FeedPerformanceTracker(
            sink: const NoOpAnalyticsEventSink(),
          );
          final bloc = createBloc(feedTracker: feedTracker);
          addTearDown(bloc.close);

          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();

          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.newVideos()));
          await pumpEventQueue();

          newVideosResult.complete(HomeFeedResult(videos: newVideos));
          await pumpEventQueue();

          followingResult.complete(HomeFeedResult(videos: followingVideos));
          await pumpEventQueue();

          expect(bloc.state.source, const VideoFeedSource.newVideos());
          expect(followingController.hasListener, isTrue);
          expect(curatedListsController.hasListener, isTrue);
          expect(feedTracker.activeSessionCount, 0);
        },
      );
    });

    group('when the Home selection cannot be saved', () {
      late SharedPreferences refusingPreferences;

      setUp(() async {
        final originalPlatform = SharedPreferencesStorePlatform.instance;
        addTearDown(() {
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesStorePlatform.instance = originalPlatform;
        });
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesStorePlatform.instance = _RefusingPreferencesStore();
        refusingPreferences = await SharedPreferences.getInstance();

        when(() => mockFollowRepository.followingPubkeys)
            .thenReturn(['author']);
        when(
          () => mockVideosRepository.getHomeFeedVideos(
            authors: ['author'],
            videoRefs: any(named: 'videoRefs'),
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(videos: createTestVideos(pageSize)),
        );
      });

      VideoFeedBloc createRefusingBloc() => VideoFeedBloc(
        videosRepository: mockVideosRepository,
        followRepository: mockFollowRepository,
        curatedListRepository: mockCuratedListRepository,
        sharedPreferences: refusingPreferences,
      );

      feedBlocTest(
        'still loads the feed on start',
        build: createRefusingBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize),
        ],
      );

      feedBlocTest(
        'still switches to the chosen source',
        build: createRefusingBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedSourceChanged(VideoFeedSource.following())),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.source.type,
            'source',
            VideoFeedSourceType.following,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize),
        ],
      );
    });

    group('VideoFeedModeChanged', () {
      feedBlocTest(
        'selecting another source hides seen videos again',
        setUp: () {
          when(
            () => mockVideosRepository.getNewVideos(
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: createTestVideos(2),
              hasMore: false,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(2),
          includesSeenVideos: true,
        ),
        act: (bloc) => bloc.add(
          const VideoFeedSourceChanged(VideoFeedSource.newVideos()),
        ),
        verify: (bloc) {
          expect(bloc.state.source, const VideoFeedSource.newVideos());
          expect(bloc.state.includesSeenVideos, isFalse);
        },
      );

      feedBlocTest(
        'following fetches followed creators without subscribed list refs',
        setUp: () {
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['pubkey']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: ['pubkey'],
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => const HomeFeedResult(videos: []));
        },
        build: createBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedSourceChanged(VideoFeedSource.following())),
        verify: (_) {
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: ['pubkey'],
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'selected subscribed list fetches only that list in list order',
        setUp: () {
          final videos = createTestVideos(2);
          when(
            () => mockCuratedListRepository.getOrderedVideoIds(':list-a'),
          ).thenReturn(['video-a', 'video-b']);
          when(
            () => mockVideosRepository.getVideosForList(['video-a', 'video-b']),
          ).thenAnswer((_) async => videos);
        },
        build: createBloc,
        act: (bloc) => bloc.add(
          const VideoFeedSourceChanged(
            VideoFeedSource.subscribedList(
              listId: ':list-a',
              listName: 'Best Vines',
            ),
          ),
        ),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.subscribedList,
              )
              .having((s) => s.hasMore, 'loading hasMore', true),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.hasMore, 'hasMore', false)
              .having((s) => s.videos.length, 'videos count', 2)
              .having((s) => s.feedSessionRevision, 'feed session', 1),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getVideosForList(['video-a', 'video-b']),
          ).called(1);
          verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          );
        },
      );

      feedBlocTest(
        'classic source fetches popular classic videos via cursor',
        setUp: () {
          final videos = createTestVideos(2);
          when(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: videos,
              paginationCursor: 'next-page',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        act: (bloc) =>
            bloc.add(const VideoFeedSourceChanged(VideoFeedSource.classic())),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having(
                (s) => s.source.type,
                'source',
                VideoFeedSourceType.classic,
              )
              .having((s) => s.hasMore, 'loading hasMore', true),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.mode, 'mode', FeedMode.classic)
              .having((s) => s.videos.length, 'videos count', 2)
              .having((s) => s.hasMore, 'hasMore', true)
              .having((s) => s.paginationCursor, 'cursor', 'next-page'),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).called(1);
          verifyNever(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          );
        },
      );

      feedBlocTest(
        'classic load-more paginates with the stored cursor (no until)',
        setUp: () {
          when(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).thenAnswer((invocation) async {
            final cursor =
                invocation.namedArguments[const Symbol('cursor')] as String?;
            if (cursor == 'cursor-2') {
              // Page 2 is stamped *newer* than page 1 so a (wrong) timestamp
              // re-sort would surface it first — pinning the server-ranked
              // append order the cursor path must preserve.
              return HomeFeedResult(
                videos: createTestVideos(
                  2,
                  idPrefix: 'page2',
                  startTimestamp: 2000,
                ),
                hasMore: false,
              );
            }
            return HomeFeedResult(
              videos: createTestVideos(
                2,
                idPrefix: 'page1',
                startTimestamp: 1000,
              ),
              paginationCursor: 'cursor-2',
              hasMore: true,
            );
          });
        },
        build: createBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.classic()));
          await pumpEventQueue();
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
        },
        verify: (bloc) {
          verify(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: 'cursor-2',
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).called(1);
          expect(bloc.state.videos.length, 4);
          expect(bloc.state.hasMore, isFalse);
          // Server-ranked order is appended as-is, never re-sorted: page 1
          // (older) stays ahead of the newer page 2.
          expect(
            bloc.state.videos.map((v) => v.id).toList(),
            ['page1-0', 'page1-1', 'page2-0', 'page2-1'],
          );
        },
      );

      feedBlocTest(
        'legacy latest mode change maps to New Videos',
        setUp: () {
          final videos = createTestVideos(5);

          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(3),
        ),
        act: (bloc) => bloc.add(const VideoFeedModeChanged(FeedMode.latest)),
        expect: () => [
          const VideoFeedBlocState(source: VideoFeedSource.newVideos()),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.mode, 'mode', FeedMode.latest)
              .having((s) => s.videos.length, 'videos count', 5),
        ],
      );

      feedBlocTest(
        'does nothing when legacy latest maps to already selected New Videos',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(5),
        ),
        act: (bloc) => bloc.add(const VideoFeedModeChanged(FeedMode.latest)),
        expect: () => <VideoFeedBlocState>[],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          );
        },
      );

      test(
        'ignores stale source response after a newer source is selected',
        () async {
          final followingVideos = createTestVideos(2, idPrefix: 'following');
          final newVideos = createTestVideos(2, idPrefix: 'new');
          final followingResult = Completer<HomeFeedResult>();
          final newVideosResult = Completer<HomeFeedResult>();

          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['pubkey']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) => followingResult.future);
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) => newVideosResult.future);

          final bloc = createBloc();
          addTearDown(bloc.close);

          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.following()));
          await pumpEventQueue();

          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.newVideos()));
          await pumpEventQueue();

          newVideosResult.complete(HomeFeedResult(videos: newVideos));
          await pumpEventQueue();
          expect(bloc.state.source, const VideoFeedSource.newVideos());
          expect(bloc.state.videos.map((video) => video.id), [
            'new-0',
            'new-1',
          ]);

          followingResult.complete(HomeFeedResult(videos: followingVideos));
          await pumpEventQueue();

          expect(bloc.state.source, const VideoFeedSource.newVideos());
          expect(bloc.state.videos.map((video) => video.id), [
            'new-0',
            'new-1',
          ]);
        },
      );
    });

    group('VideoFeedLoadMoreRequested', () {
      late Completer<HomeFeedResult> loadMoreResult;
      late Completer<HomeFeedResult> sourceChangeResult;
      late List<VideoEvent> moreVideos;
      late List<VideoEvent> newVideos;

      setUp(() {
        loadMoreResult = Completer<HomeFeedResult>();
        sourceChangeResult = Completer<HomeFeedResult>();
        moreVideos = createTestVideos(2, idPrefix: 'more');
        newVideos = createTestVideos(2, idPrefix: 'new');

        addTearDown(() {
          if (!loadMoreResult.isCompleted) {
            loadMoreResult.complete(HomeFeedResult(videos: moreVideos));
          }
          if (!sourceChangeResult.isCompleted) {
            sourceChangeResult.complete(HomeFeedResult(videos: newVideos));
          }
        });
      });

      feedBlocTest(
        'clears stale pagination loading flag when source changes',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) => loadMoreResult.future);
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) => sourceChangeResult.future);
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          paginationCursor: 'page-2',
          source: const VideoFeedSource.following(),
          videos: createTestVideos(3),
        ),
        act: (bloc) async {
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();

          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.newVideos()));
          await pumpEventQueue();

          sourceChangeResult.complete(HomeFeedResult(videos: newVideos));
          await pumpEventQueue();

          loadMoreResult.complete(HomeFeedResult(videos: moreVideos));
          await pumpEventQueue();
        },
        expect: () => [
          isA<VideoFeedBlocState>()
              .having(
                (s) => s.source,
                'source',
                const VideoFeedSource.following(),
              )
              .having((s) => s.isLoadingMore, 'isLoadingMore', isTrue),
          isA<VideoFeedBlocState>()
              .having(
                (s) => s.source,
                'source',
                const VideoFeedSource.newVideos(),
              )
              .having((s) => s.status, 'status', VideoFeedStatus.loading)
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
          isA<VideoFeedBlocState>()
              .having(
                (s) => s.source,
                'source',
                const VideoFeedSource.newVideos(),
              )
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse)
              .having((s) => s.videos.map((video) => video.id), 'video ids', [
                'new-0',
                'new-1',
              ]),
        ],
      );

      // getNewVideos reports hasMore itself, so the newVideos source paginates
      // on that flag instead of the "did anything new arrive" fallback. A page
      // that adds videos but says the source is dry must stop pagination.
      feedBlocTest(
        'stops newVideos pagination on the repository hasMore flag',
        setUp: () {
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: 'p:next-page',
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: moreVideos, hasMore: false),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(3),
          paginationCursor: 'p:next-page',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        skip: 1,
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse)
              .having((s) => s.videos, 'videos', hasLength(5))
              .having((s) => s.hasMore, 'hasMore', isFalse),
        ],
      );

      // New Videos falls back to `until` pagination when the repository returns
      // no cursor (Funnelcake outage or a legacy bare-list response), so a
      // cursor-less page must not be read as exhaustion.
      feedBlocTest(
        'pages newVideos by until when the repository returns no cursor',
        setUp: () {
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: moreVideos, hasMore: true),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(3),
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        skip: 1,
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse)
              .having((s) => s.videos, 'videos', hasLength(5))
              .having((s) => s.hasMore, 'hasMore', isTrue)
              .having((s) => s.paginationCursor, 'paginationCursor', isNull),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'applies removedKeys and exact-ID replacements across skipped and '
        'final newVideos pages',
        setUp: () {
          final updatedExisting = createTestVideos(2)[1].copyWith(
            warnLabels: const ['nudity'],
          );
          final pageThreeVideos = [
            updatedExisting,
            ...createTestVideos(2, startTimestamp: 1000, idPrefix: 'fresh'),
          ];
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: 'p:page-2',
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: const [],
              hasMore: true,
              paginationCursor: 'p:page-3',
              removedKeys: {createTestVideos(2).first.id},
            ),
          );
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: 'p:page-3',
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: pageThreeVideos,
              hasMore: false,
              paginationCursor: 'p:page-4',
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(2),
          paginationCursor: 'p:page-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        verify: (bloc) {
          expect(bloc.state.isLoadingMore, isFalse);
          expect(
            bloc.state.videos.map((v) => v.id),
            ['video-1', 'fresh-0', 'fresh-1'],
          );
          expect(bloc.state.videos.first.warnLabels, ['nudity']);
          expect(bloc.state.hasMore, isFalse);
        },
      );

      feedBlocTest(
        'rejects exact-ID WebM replacements on iOS during newVideos loadMore',
        setUp: () {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final mp4 = createTestVideos(1).single;
          final webmReplacement = mp4.copyWith(
            videoUrl: 'https://example.com/video-0.webm',
          );
          final nextVideo = createTestVideos(
            1,
            startTimestamp: 1000,
            idPrefix: 'next',
          ).single;
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: 'p:ios-2',
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [webmReplacement, nextVideo],
              hasMore: false,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(1),
          paginationCursor: 'p:ios-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        verify: (bloc) {
          expect(bloc.state.videos.any((v) => v.isWebM), isFalse);
          expect(bloc.state.videos.map((v) => v.id), ['next-0']);
        },
      );

      feedBlocTest(
        'retries an empty newVideos feed with a saved cursor after a skipped '
        'page removes the last video and the follow-up fetch fails',
        setUp: () {
          final onlyVideo = createTestVideos(1).single;
          final recovered = createTestVideos(
            1,
            startTimestamp: 900,
            idPrefix: 'recovered',
          ).single;
          var pageThreeCalls = 0;
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: 'p:skip-1',
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: const [],
              hasMore: true,
              paginationCursor: 'p:retry-2',
              removedKeys: {onlyVideo.id},
            ),
          );
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: 'p:retry-2',
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async {
            pageThreeCalls++;
            if (pageThreeCalls == 1) {
              throw const FunnelcakeApiException(
                message: 'timeout',
                statusCode: 503,
              );
            }
            return HomeFeedResult(videos: [recovered], hasMore: false);
          });
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(1),
          paginationCursor: 'p:skip-1',
        ),
        act: (bloc) async {
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          bloc.add(const VideoFeedLoadMoreRequested());
        },
        verify: (bloc) {
          expect(bloc.state.videos.map((v) => v.id), ['recovered-0']);
          expect(bloc.state.hasMore, isFalse);
        },
      );

      feedBlocTest(
        'prunes removedKeys on RelayPaginationStalledException and preserves '
        'retry cursor in newVideos',
        setUp: () {
          final onlyVideo = createTestVideos(1).single;
          final recovered = createTestVideos(
            1,
            startTimestamp: 900,
            idPrefix: 'after-stall',
          ).single;
          var calls = 0;
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: 'relay:200:w1',
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async {
            calls++;
            if (calls == 1) {
              throw RelayPaginationStalledException(
                removedKeys: {onlyVideo.id},
              );
            }
            return HomeFeedResult(videos: [recovered], hasMore: false);
          });
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(1),
          paginationCursor: 'relay:200:w1',
        ),
        act: (bloc) async {
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          bloc.add(const VideoFeedLoadMoreRequested());
        },
        verify: (bloc) {
          expect(bloc.state.videos.map((v) => v.id), ['after-stall-0']);
          expect(bloc.state.hasMore, isFalse);
        },
      );

      feedBlocTest(
        'filters retained unsupported WebM videos on iOS during newVideos '
        'refresh before applying creator limit',
        setUp: () {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          const sharedPubkey =
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
          final retainedWebm = VideoEvent(
            id: 'retained-webm',
            pubkey: sharedPubkey,
            createdAt: 2000,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(2000 * 1000),
            videoUrl: 'https://example.com/retained.webm',
            mimeType: 'video/webm',
          );
          final validMp4A = VideoEvent(
            id: 'valid-mp4-a',
            pubkey: sharedPubkey,
            createdAt: 1900,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1900 * 1000),
            videoUrl: 'https://example.com/a.mp4',
            mimeType: 'video/mp4',
          );
          final validMp4B = VideoEvent(
            id: 'valid-mp4-b',
            pubkey: sharedPubkey,
            createdAt: 1800,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1800 * 1000),
            videoUrl: 'https://example.com/b.mp4',
            mimeType: 'video/mp4',
          );
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [retainedWebm, validMp4A, validMp4B],
              hasMore: false,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(1),
        ),
        act: (bloc) async {
          bloc.add(const VideoFeedRefreshRequested());
          await pumpEventQueue();
          bloc.add(const VideoFeedRefreshRequested());
        },
        verify: (bloc) {
          expect(bloc.state.videos.any((v) => v.isWebM), isFalse);
          expect(
            bloc.state.videos.map((v) => v.id),
            ['valid-mp4-a', 'valid-mp4-b'],
          );
        },
      );

      test(
        'delayed page-1 enrichment does not overwrite same-ID warning labels '
        'applied by page 2 in VideoFeedBloc',
        () async {
          final initialVideos = createTestVideos(2, idPrefix: 'warn');
          final warnedV0 = initialVideos.first.copyWith(
            warnLabels: const ['nsfw'],
          );
          final nextVideo = createTestVideos(
            1,
            startTimestamp: 900,
            idPrefix: 'warn-next',
          ).single;

          final page1Enrich = Completer<List<VideoEvent>>();
          var enrichCall = 0;

          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((invocation) async {
            final cursor = invocation.namedArguments[#cursor] as String?;
            if (cursor == null) {
              return HomeFeedResult(
                videos: initialVideos,
                hasMore: true,
                paginationCursor: 'p2',
              );
            }
            return HomeFeedResult(
              videos: [warnedV0, nextVideo],
              hasMore: false,
            );
          });

          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            enrichVideos: (videos) {
              enrichCall++;
              if (enrichCall == 1) return page1Enrich.future;
              return Future.value(videos);
            },
          );
          addTearDown(bloc.close);

          bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
          await pumpEventQueue();
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(bloc.state.videos.first.warnLabels, ['nsfw']);

          // Delayed page-1 enrichment completes with stale unwarned v0 and
          // enriched v1. v0's warning labels must survive.
          page1Enrich.complete([
            initialVideos[0],
            initialVideos[1].copyWith(title: 'Enriched'),
          ]);
          await pumpEventQueue();

          expect(bloc.state.videos[0].id, initialVideos[0].id);
          expect(bloc.state.videos[0].warnLabels, ['nsfw']);
          expect(bloc.state.videos[1].title, 'Enriched');
        },
      );

      feedBlocTest(
        'preserves active playing video index when pagination removes an '
        'earlier video before currentIndex',
        setUp: () {
          final videos = createTestVideos(3, idPrefix: 'play');
          final extra = createTestVideos(
            1,
            startTimestamp: 800,
            idPrefix: 'play-next',
          ).single;
          var calls = 0;
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async {
            calls++;
            if (calls == 1) {
              // Page 2 removes video A (index 0) and skips onto page 3.
              return HomeFeedResult(
                videos: const [],
                hasMore: true,
                paginationCursor: 'p3',
                removedKeys: {videos[0].id},
              );
            }
            if (calls == 2) {
              return HomeFeedResult(
                videos: [extra],
                hasMore: true,
                paginationCursor: 'p4',
              );
            }
            // Stalled page removes active video B (now at index 0), clamping.
            throw RelayPaginationStalledException(removedKeys: {videos[1].id});
          });
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.newVideos(),
          videos: createTestVideos(3, idPrefix: 'play'),
          currentIndex: 1,
          paginationCursor: 'p2',
        ),
        act: (bloc) async {
          // Playing B at index 1 in [A, B, C]; A is removed -> B moves to 0.
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(bloc.state.videos[bloc.state.currentIndex].id, 'play-1');
          expect(bloc.state.currentIndex, 0);

          // Stalled removal of B at index 0 -> clamps cleanly to index 0 (C).
          bloc.add(const VideoFeedLoadMoreRequested());
        },
        verify: (bloc) {
          expect(bloc.state.videos[bloc.state.currentIndex].id, 'play-2');
          expect(bloc.state.currentIndex, 0);
        },
      );

      feedBlocTest(
        'uses recommendations pagination path for forYou mode',
        setUp: () {
          final moreVideos = createTestVideos(
            2,
            startTimestamp: 1000,
            idPrefix: 'recommended',
          );

          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: moreVideos,
              paginationCursor: 'rec-page-3',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: createTestVideos(pageSize, startTimestamp: 2000),
          paginationCursor: 'rec-page-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.length, 'videos count', pageSize + 2)
              .having((s) => s.hasMore, 'hasMore', true),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: 'rec-page-2',
              revalidate: any(named: 'revalidate'),
            ),
          ).called(1);
          verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          );
        },
      );

      feedBlocTest(
        'continues For You pagination past a duplicate-only recovery page',
        setUp: () {
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              cursor: 'fallback-cursor',
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [createTestVideo('already-queued')],
              paginationCursor: 'next-recommendations',
              hasMore: true,
            ),
          );
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              cursor: 'next-recommendations',
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [createTestVideo('discovered')],
              paginationCursor: 'later-recommendations',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [createTestVideo('already-queued')],
          paginationCursor: 'fallback-cursor',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        skip: 1,
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', true)
              .having(
                (s) => s.paginationCursor,
                'paginationCursor',
                'next-recommendations',
              ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.map((v) => v.id), 'video IDs', [
                'already-queued',
                'discovered',
              ])
              .having(
                (s) => s.paginationCursor,
                'paginationCursor',
                'later-recommendations',
              ),
        ],
      );

      feedBlocTest(
        'preserves forYou recommendation order when next page has newer '
        'createdAt timestamps',
        setUp: () {
          final newerVideos = [
            createTestVideo('newer-c', createdAt: 5000),
            createTestVideo('newer-d', createdAt: 4999),
          ];

          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: newerVideos,
              paginationCursor: 'rec-page-3',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [
            createTestVideo('old-a', createdAt: 1000),
            createTestVideo('old-b', createdAt: 999),
          ],
          paginationCursor: 'rec-page-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having(
                (s) => s.videos.map((v) => v.id).toList(),
                'video ids',
                equals(['old-a', 'old-b', 'newer-c', 'newer-d']),
              ),
        ],
      );

      feedBlocTest(
        'filters duplicate IDs from the next forYou page while preserving '
        'order',
        setUp: () {
          final nextPage = [
            createTestVideo('old-b', createdAt: 5000),
            createTestVideo('newer-c', createdAt: 4999),
          ];

          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: nextPage,
              paginationCursor: 'rec-page-3',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [
            createTestVideo('old-a', createdAt: 1000),
            createTestVideo('old-b', createdAt: 999),
          ],
          paginationCursor: 'rec-page-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having(
                (s) => s.videos.map((v) => v.id).toList(),
                'video ids',
                equals(['old-a', 'old-b', 'newer-c']),
              ),
        ],
      );

      feedBlocTest(
        'appends following pages in server order on load more',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [createTestVideo('recent-b', createdAt: 4000)],
              paginationCursor: 'page-3',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          // An edit put a long-published video at the top of the
          // revision-ordered feed; its publication time is the oldest here.
          videos: [
            createTestVideo('edited-old', createdAt: 1000),
            createTestVideo('recent-a', createdAt: 5000),
          ],
          paginationCursor: 'page-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having(
                (s) => s.videos.map((v) => v.id).toList(),
                'video ids',
                equals(['edited-old', 'recent-a', 'recent-b']),
              )
              .having((s) => s.paginationCursor, 'paginationCursor', 'page-3')
              .having((s) => s.hasMore, 'hasMore', isTrue),
        ],
      );

      feedBlocTest(
        'loads more following videos from the repository cursor, not the '
        'oldest publication time',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [createTestVideo('recent-b', createdAt: 1791990000)],
              paginationCursor: '1791980000',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          // Published two months before the rest of the page, but edited
          // today, so the server ranks it with today's revisions.
          videos: [
            createTestVideo('edited-old', createdAt: 1786800000),
            createTestVideo('recent-a', createdAt: 1792000000),
          ],
          paginationCursor: '1791995000',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        verify: (_) {
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: '1791995000',
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'stops following pagination when the repository returns no cursor',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [createTestVideo('last-c', createdAt: 1998)],
              hasMore: false,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: [
            createTestVideo('old-a', createdAt: 2000),
            createTestVideo('old-b', createdAt: 1999),
          ],
          paginationCursor: 'page-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.hasMore, 'hasMore', false)
              .having((s) => s.paginationCursor, 'paginationCursor', isNull)
              .having((s) => s.videos.length, 'videos count', 3),
        ],
      );

      feedBlocTest(
        'deduplicates republished following videos by addressable identity',
        setUp: () {
          const author =
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn([author]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [
                createTestVideo(
                  'republished-event-id',
                  pubkey: author,
                  vineId: 'shared-d-tag',
                  createdAt: 1999,
                ),
                createTestVideo('new-video', createdAt: 1998),
              ],
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: [
            createTestVideo(
              'original-event-id',
              pubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
              vineId: 'shared-d-tag',
              createdAt: 2000,
            ),
          ],
          paginationCursor: 'page-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having(
                (s) => s.videos.map((v) => v.id),
                'video ids',
                equals(['original-event-id', 'new-video']),
              ),
        ],
      );

      feedBlocTest(
        'keeps same d-tag videos from different authors',
        setUp: () {
          const authorB =
              'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn([authorB]);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [
                createTestVideo(
                  'author-b-event',
                  pubkey: authorB,
                  vineId: 'shared-d-tag',
                  createdAt: 1999,
                ),
              ],
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: [
            createTestVideo(
              'author-a-event',
              pubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
              vineId: 'shared-d-tag',
              createdAt: 2000,
            ),
          ],
          paginationCursor: 'page-2',
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.length, 'videos count', 2),
        ],
      );

      feedBlocTest(
        'reads the first forYou page when the cached window has no cursor',
        setUp: () {
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: [createTestVideo('rec-first', createdAt: 5000)],
              paginationCursor: 'rec-page-2',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: createTestVideos(pageSize, startTimestamp: 2000),
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.last.id, 'appended video', 'rec-first')
              .having((s) => s.paginationCursor, 'cursor', 'rec-page-2')
              .having((s) => s.hasMore, 'hasMore', isTrue),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'appends new videos to existing list',
        setUp: () {
          // Use different ID prefix to ensure unique videos
          final moreVideos = createTestVideos(
            pageSize,
            startTimestamp: 1000,
            idPrefix: 'more',
          );

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: moreVideos,
              paginationCursor: 'next-page',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          paginationCursor: 'page-2',
          mode: FeedMode.following,
          videos: createTestVideos(pageSize, startTimestamp: 2000),
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.length, 'videos count', pageSize * 2)
              .having((s) => s.hasMore, 'hasMore', true),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'does nothing when not in success state',
        build: createBloc,
        seed: () => const VideoFeedBlocState(),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'does nothing when already loading more',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: createTestVideos(5),
          isLoadingMore: true,
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'does nothing when hasMore is false',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: createTestVideos(5),
          hasMore: false,
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'does nothing when videos list is empty',
        build: createBloc,
        seed: () => const VideoFeedBlocState(status: VideoFeedStatus.success),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'keeps hasMore true when fewer than page size returned from load more',
        setUp: () {
          // Return fewer videos than page size with unique IDs.
          // Server-side filtering can reduce the count below _pageSize
          // even when more content exists.
          final moreVideos = createTestVideos(
            2,
            startTimestamp: 1000,
            idPrefix: 'more',
          );

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: moreVideos,
              paginationCursor: 'next-page',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          paginationCursor: 'page-2',
          mode: FeedMode.following,
          videos: createTestVideos(pageSize, startTimestamp: 2000),
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.length, 'videos count', pageSize + 2)
              .having((s) => s.hasMore, 'hasMore', true),
        ],
      );

      feedBlocTest(
        'sets hasMore to false when empty list returned from load more',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => const HomeFeedResult(videos: []));
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          paginationCursor: 'page-2',
          mode: FeedMode.following,
          videos: createTestVideos(pageSize, startTimestamp: 2000),
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.length, 'videos count', pageSize)
              .having((s) => s.hasMore, 'hasMore', false),
        ],
      );

      late Completer<HomeFeedResult> paginationResponse;

      feedBlocTest(
        'drops concurrent requests via droppable transformer',
        setUp: () {
          paginationResponse = Completer<HomeFeedResult>();

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) => paginationResponse.future);
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          paginationCursor: 'page-2',
          mode: FeedMode.following,
          videos: createTestVideos(pageSize, startTimestamp: 2000),
        ),
        act: (bloc) async {
          // Fire multiple events simultaneously — droppable should
          // process only the first and drop the rest while it's running.
          bloc
            ..add(const VideoFeedLoadMoreRequested())
            ..add(const VideoFeedLoadMoreRequested())
            ..add(const VideoFeedLoadMoreRequested());
          try {
            // Process all three requests while the first response stays pending.
            await pumpEventQueue();
            expect(bloc.state.isLoadingMore, isTrue);
          } finally {
            paginationResponse.complete(
              HomeFeedResult(
                videos: createTestVideos(
                  pageSize,
                  startTimestamp: 1000,
                  idPrefix: 'more',
                ),
              ),
            );
          }
          await bloc.stream.firstWhere((state) => !state.isLoadingMore);
        },
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (state) => state.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          isA<VideoFeedBlocState>()
              .having((state) => state.isLoadingMore, 'isLoadingMore', isFalse)
              .having(
                (state) => state.videos.length,
                'video count',
                pageSize * 2,
              ),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'deduplicates overlapping videos from Funnelcake and Nostr',
        setUp: () {
          // Return videos that partially overlap with existing ones.
          // This happens when Funnelcake runs out and Nostr returns
          // some of the same videos.
          createTestVideos(3, startTimestamp: 2000, idPrefix: 'existing');
          final overlappingVideos = [
            // 2 duplicates (same IDs as existing)
            ...createTestVideos(2, startTimestamp: 2000, idPrefix: 'existing'),
            // 3 truly new
            ...createTestVideos(3, startTimestamp: 1000, idPrefix: 'new'),
          ];

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: overlappingVideos,
              paginationCursor: 'next-page',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          paginationCursor: 'page-2',
          mode: FeedMode.following,
          videos: createTestVideos(
            3,
            startTimestamp: 2000,
            idPrefix: 'existing',
          ),
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              // 3 existing + 3 new = 6 (2 duplicates removed)
              .having((s) => s.videos.length, 'videos count', 6)
              .having((s) => s.hasMore, 'hasMore', true),
        ],
      );

      feedBlocTest(
        'resets isLoadingMore on error',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenThrow(Exception('Network error'));
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          paginationCursor: 'page-2',
          mode: FeedMode.following,
          videos: createTestVideos(5),
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videos.length, 'videos count', 5),
        ],
      );
    });

    group('VideoFeedRefreshRequested', () {
      feedBlocTest(
        'marks an empty Following that left out seen videos as caught up',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => const HomeFeedResult(
              videos: [],
              hasMore: false,
              seenVideosHidden: true,
            ),
          );
        },
        build: createBloc,
        seed: () => const VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
        ),
        act: (bloc) => bloc.add(const VideoFeedRefreshRequested()),
        skip: 1,
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((s) => s.videos, 'videos', isEmpty)
              .having((s) => s.isCaughtUp, 'isCaughtUp', isTrue),
        ],
      );

      feedBlocTest(
        'clears videos and reloads from beginning',
        setUp: () {
          final freshVideos = createTestVideos(pageSize);

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: freshVideos,
              paginationCursor: 'next-page',
              hasMore: true,
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(10), // Previous videos
          hasMore: false,
        ),
        act: (bloc) => bloc.add(const VideoFeedRefreshRequested()),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize)
              .having((s) => s.hasMore, 'hasMore', true)
              .having((s) => s.feedSessionRevision, 'feed session', 1),
        ],
        verify: (_) {
          // Verify called without 'until' parameter (fresh fetch)
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'clears error on refresh',
        setUp: () {
          final videos = createTestVideos(5);

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        seed: () => const VideoFeedBlocState(
          status: VideoFeedStatus.failure,
          mode: FeedMode.following,
          error: VideoFeedError.loadFailed,
        ),
        act: (bloc) => bloc.add(const VideoFeedRefreshRequested()),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.error, 'error', isNull),
        ],
      );
    });

    group('VideoFeedSeenVideosRequested', () {
      feedBlocTest(
        'reloads Following with the videos the viewer has seen',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
              hideSeen: false,
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: createTestVideos(3),
              hasMore: false,
            ),
          );
        },
        build: createBloc,
        seed: () => const VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          hasMore: false,
          seenVideosHidden: true,
        ),
        act: (bloc) => bloc.add(const VideoFeedSeenVideosRequested()),
        expect: () => [
          const VideoFeedBlocState(
            mode: FeedMode.following,
            seenVideosHidden: true,
            includesSeenVideos: true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 3)
              .having((s) => s.includesSeenVideos, 'includes seen', isTrue),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
              hideSeen: false,
            ),
          ).called(1);
        },
      );
    });

    group('VideoFeedAutoRefreshRequested', () {
      feedBlocTest(
        'refreshes when on home mode and data is stale',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          autoRefreshMinInterval: Duration.zero,
        ),
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(3),
        ),
        act: (bloc) => bloc.add(const VideoFeedAutoRefreshRequested()),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize),
        ],
      );

      feedBlocTest(
        'revalidates New when data is stale',
        setUp: () {
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: createTestVideos(pageSize)),
          );
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          autoRefreshMinInterval: Duration.zero,
        ),
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.latest,
          videos: createTestVideos(5),
        ),
        act: (bloc) => bloc.add(const VideoFeedAutoRefreshRequested()),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.latest),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              revalidate: true,
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'does nothing when mode is classic',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.classic,
          videos: createTestVideos(5),
        ),
        act: (bloc) => bloc.add(const VideoFeedAutoRefreshRequested()),
        expect: () => <VideoFeedBlocState>[],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          );
        },
      );

      feedBlocTest(
        'refreshes forYou when data is stale',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          autoRefreshMinInterval: Duration.zero,
        ),
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: createTestVideos(3),
        ),
        act: (bloc) => bloc.add(const VideoFeedAutoRefreshRequested()),
        expect: () => [
          const VideoFeedBlocState(),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: true,
              revalidate: any(named: 'revalidate'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'does nothing for forYou when data is fresh '
        '(last refresh within auto-refresh interval)',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          // Large interval so data is always considered fresh
          autoRefreshMinInterval: const Duration(hours: 1),
        ),
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: createTestVideos(pageSize),
        ),
        act: (bloc) async {
          // First, trigger a load so _lastRefreshedAt gets set
          final loaded = bloc.stream.firstWhere(
            (state) => state.status == VideoFeedStatus.success,
          );
          bloc.add(const VideoFeedStarted());
          await loaded;

          // Now the auto-refresh should be skipped (data is fresh)
          bloc.add(const VideoFeedAutoRefreshRequested());
        },
        skip: 2, // Skip the loading + success from VideoFeedStarted
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'does nothing when data is fresh '
        '(last refresh within auto-refresh interval)',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          // Large interval so data is always considered fresh
          autoRefreshMinInterval: const Duration(hours: 1),
        ),
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(pageSize),
        ),
        act: (bloc) async {
          // First, trigger a load so _lastRefreshedAt gets set
          final loaded = bloc.stream.firstWhere(
            (state) => state.status == VideoFeedStatus.success,
          );
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await loaded;

          // Now the auto-refresh should be skipped (data is fresh)
          bloc.add(const VideoFeedAutoRefreshRequested());
        },
        skip: 2, // Skip the loading + success from VideoFeedStarted
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'refreshes when auto-refresh interval has elapsed',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          autoRefreshMinInterval: Duration.zero,
        ),
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: createTestVideos(pageSize),
        ),
        act: (bloc) async {
          // First load sets _lastRefreshedAt
          final loaded = bloc.stream.firstWhere(
            (state) => state.status == VideoFeedStatus.success,
          );
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await loaded;

          // With Duration.zero interval, this should refresh
          bloc.add(const VideoFeedAutoRefreshRequested());
        },
        skip: 2, // Skip the loading + success from VideoFeedStarted
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize),
        ],
      );

      feedBlocTest(
        'refreshes when _lastRefreshedAt is null '
        '(feed never loaded successfully)',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        seed: () => const VideoFeedBlocState(
          status: VideoFeedStatus.failure,
          mode: FeedMode.following,
          error: VideoFeedError.loadFailed,
        ),
        act: (bloc) => bloc.add(const VideoFeedAutoRefreshRequested()),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize),
        ],
      );
    });

    group('VideoFeedFollowingListChanged', () {
      feedBlocTest(
        'failed quiet refresh releases paging flag',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys)
              .thenReturn(['new-author']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
            ),
          ).thenThrow(Exception('relay failed'));
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          isLoadingMore: true,
          videos: createTestVideos(3),
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedFollowingListChanged(['new-author'])),
        verify: (bloc) => expect(bloc.state.isLoadingMore, isFalse),
      );

      feedBlocTest(
        'silently refreshes home feed on follow list change',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['new-author']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(3),
          feedSessionRevision: 4,
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedFollowingListChanged(['new-author'])),
        expect: () => [
          // No loading state — silent refresh replaces in-place
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize)
              .having((s) => s.mode, 'mode', FeedMode.following)
              .having((s) => s.feedSessionRevision, 'feed session', 4),
        ],
      );

      feedBlocTest(
        'does nothing when mode is not home',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.latest,
          videos: createTestVideos(5),
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedFollowingListChanged(['new-author'])),
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'does nothing when feed is still loading',
        build: createBloc,
        seed: () => const VideoFeedBlocState(mode: FeedMode.following),
        act: (bloc) =>
            bloc.add(const VideoFeedFollowingListChanged(['new-author'])),
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'transitions from noFollowedUsers to loaded feed',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['first-follow']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        seed: () => const VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          hasMore: false,
          error: VideoFeedError.noFollowedUsers,
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedFollowingListChanged(['first-follow'])),
        expect: () => [
          // No loading state — silent refresh replaces in-place
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize)
              .having((s) => s.error, 'error', isNull),
        ],
      );

      feedBlocTest(
        'skips initial follow list replay to avoid redundant API call',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['author']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          // Wait for initial load to complete (Funnelcake loaded content)
          await Future<void>.delayed(Duration.zero);
          // An unchanged empty replay leaves the already loaded feed intact.
          followingController.add(['author']);
        },
        skip: 2, // Skip loading + success from VideoFeedStarted
        expect: () => <VideoFeedBlocState>[],
        verify: (_) {
          // Called only once — the replay is skipped, no redundant call
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'silently refreshes on second follow list emission after feed '
        'is empty (Funnelcake failed)',
        setUp: () {
          final videos = createTestVideos(pageSize);
          var callCount = 0;

          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['author']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async {
            callCount++;
            if (callCount == 1) {
              return const HomeFeedResult(videos: []);
            }
            return HomeFeedResult(videos: videos);
          });
        },
        build: createBloc,
        act: (bloc) async {
          final followingSubscribed = Completer<void>();
          followingController.onListen = () {
            if (!followingSubscribed.isCompleted) {
              followingSubscribed.complete();
            }
          };
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await followingSubscribed.future.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('bloc never subscribed to the follow stream'),
          );
          expect(bloc.state.status, VideoFeedStatus.success);
          expect(bloc.state.videos, isEmpty);
          // First emission is skipped (BehaviorSubject replay)
          followingController.add(['author']);
          await pumpEventQueue();
          expect(bloc.state.videos, isEmpty);
          final recovered = bloc.stream.firstWhere(
            (state) =>
                state.status == VideoFeedStatus.success &&
                state.videos.length == pageSize,
          );
          // Second emission triggers recovery
          followingController.add(['author', 'new-follow']);
          await recovered.timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('empty-feed recovery never ran'),
          );
        },
        skip: 2, // Skip loading + success(empty) from VideoFeedStarted
        expect: () => [
          // No loading state — silent refresh replaces in-place
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize),
        ],
        verify: (_) {
          // Called twice: initial (empty), then recovery on 2nd emission
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(2);
        },
      );

      feedBlocTest(
        'silently refreshes on runtime follow list changes '
        '(skips initial replay)',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['author']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await Future<void>.delayed(Duration.zero);
          // First emission is skipped (BehaviorSubject replay)
          followingController.add(['author']);
          await Future<void>.delayed(Duration.zero);
          // Runtime follow — triggers silent refresh
          followingController.add(['author', 'new-author']);
        },
        skip: 2, // Skip loading + success from VideoFeedStarted
        // The identical silent refresh stays in the current session, so there
        // is no distinct state to emit.
        expect: () => <VideoFeedBlocState>[],
        verify: (_) {
          // Called 2 times: initial + runtime (replay is skipped)
          verify(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).called(2);
        },
      );
    });

    group('VideoFeedCuratedListsChanged', () {
      feedBlocTest(
        'updates subscribed lists without refreshing plain Following',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(3),
        ),
        act: (bloc) =>
            bloc.add(VideoFeedCuratedListsChanged([createTestList()])),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((s) => s.subscribedLists, 'lists', hasLength(1))
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 3),
        ],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          );
        },
      );

      feedBlocTest(
        'refreshes selected subscribed list when curated lists change',
        setUp: () {
          final videos = createTestVideos(2);
          when(
            () => mockCuratedListRepository.getOrderedVideoIds(':list-a'),
          ).thenReturn(['video-a', 'video-b']);
          when(
            () => mockVideosRepository.getVideosForList(['video-a', 'video-b']),
          ).thenAnswer((_) async => videos);
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.subscribedList(
            listId: ':list-a',
            listName: 'Best Vines',
          ),
          videos: createTestVideos(3),
        ),
        act: (bloc) =>
            bloc.add(VideoFeedCuratedListsChanged([createTestList()])),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.loading)
              .having((s) => s.subscribedLists, 'lists', hasLength(1)),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', 2)
              .having((s) => s.hasMore, 'hasMore', false),
        ],
      );

      feedBlocTest(
        'falls back to forYou when selected subscribed list is unsubscribed',
        setUp: () async {
          SharedPreferences.setMockInitialValues({
            'video_feed_mode': 'list:list-a',
          });
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: createTestVideos(2)),
          );
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
        ),
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: const VideoFeedSource.subscribedList(
            listId: ':list-a',
            listName: 'Best Vines',
          ),
          subscribedLists: [createTestList()],
          videos: createTestVideos(3),
        ),
        // List-a is no longer in the subscribed set — emulates unsubscribe.
        act: (bloc) => bloc.add(const VideoFeedCuratedListsChanged()),
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.loading)
              .having(
                (s) => s.source.type,
                'source type',
                VideoFeedSourceType.forYou,
              )
              .having((s) => s.subscribedLists, 'lists', isEmpty),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having(
                (s) => s.source.type,
                'source type',
                VideoFeedSourceType.forYou,
              )
              .having((s) => s.videos.length, 'videos count', 2),
        ],
        verify: (_) {
          verify(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'does not refresh plain Following when curated lists change',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(3),
        ),
        act: (bloc) => bloc.add(const VideoFeedCuratedListsChanged()),
        expect: () => <VideoFeedBlocState>[],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          );
        },
      );

      feedBlocTest(
        'does nothing when mode is not home',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.latest,
          videos: createTestVideos(5),
        ),
        act: (bloc) => bloc.add(const VideoFeedCuratedListsChanged()),
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'does nothing when feed is still loading',
        build: createBloc,
        seed: () => const VideoFeedBlocState(mode: FeedMode.following),
        act: (bloc) => bloc.add(const VideoFeedCuratedListsChanged()),
        expect: () => <VideoFeedBlocState>[],
      );

      feedBlocTest(
        'subscribes to subscribedListsStream on startup',
        setUp: () {
          final videos = createTestVideos(pageSize);

          when(
            () => mockFollowRepository.followingPubkeys,
          ).thenReturn(['author']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          // Wait for initial load to complete
          await Future<void>.delayed(Duration.zero);
          // An unchanged empty replay leaves the already loaded feed intact.
          curatedListsController.add(const []);
          await Future<void>.delayed(Duration.zero);
          // Second emission updates state.subscribedLists.
          curatedListsController.add([createTestList()]);
        },
        skip: 2, // Skip loading + success from VideoFeedStarted
        expect: () => [
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'videos count', pageSize)
              .having((s) => s.subscribedLists, 'lists', hasLength(1)),
        ],
      );

      feedBlocTest(
        'does not fetch home attribution when plain Following curated lists change',
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: createTestVideos(3),
        ),
        act: (bloc) => bloc.add(const VideoFeedCuratedListsChanged()),
        expect: () => <VideoFeedBlocState>[],
        verify: (_) {
          verifyNever(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          );
        },
      );

      feedBlocTest(
        'merges attribution metadata on load more',
        setUp: () {
          final moreVideos = createTestVideos(
            pageSize,
            startTimestamp: 1000,
            idPrefix: 'more',
          );

          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: moreVideos,
              videoListSources: {
                'more-0': {'list-2'},
              },
              listOnlyVideoIds: {'more-0'},
            ),
          );
        },
        build: createBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          paginationCursor: 'page-2',
          mode: FeedMode.following,
          videos: createTestVideos(pageSize, startTimestamp: 2000),
          videoListSources: const {
            'existing-0': {'list-1'},
          },
          listOnlyVideoIds: const {'existing-0'},
        ),
        act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            true,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.isLoadingMore, 'isLoadingMore', false)
              .having((s) => s.videoListSources, 'videoListSources', {
                'existing-0': {'list-1'},
                'more-0': {'list-2'},
              })
              .having((s) => s.listOnlyVideoIds, 'listOnlyVideoIds', {
                'existing-0',
                'more-0',
              }),
        ],
      );
    });

    group('followed people lists', () {
      // Full-length 64-char pubkeys — never truncate.
      final viewer = 'e' * 64;
      final listOwner = 'f' * 64;
      final memberA = '1' * 64;
      final memberB = '2' * 64;

      late _MockPeopleListsRepository peopleListsRepository;
      late StreamController<List<PeopleListSearchResult>> followedController;
      late Completer<List<PeopleListSearchResult>> staleRead;

      setUp(() {
        peopleListsRepository = _MockPeopleListsRepository();
        when(
          () => peopleListsRepository.syncFollowedLists(
            viewerPubkey: any(named: 'viewerPubkey'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((_) async {});
        followedController =
            StreamController<List<PeopleListSearchResult>>.broadcast();
        when(
          () => peopleListsRepository.watchFollowedLists(viewerPubkey: viewer),
        ).thenAnswer((_) => followedController.stream);
        when(
          () => peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
        ).thenAnswer((_) async => []);
        when(
          () => peopleListsRepository.isFollowingList(
            viewerPubkey: any(named: 'viewerPubkey'),
            ownerPubkey: any(named: 'ownerPubkey'),
            listId: any(named: 'listId'),
          ),
        ).thenAnswer((_) async => false);
      });

      tearDown(() => followedController.close());

      PeopleListSearchResult followedList({
        String id = 'crew',
        String name = 'Crew',
        List<String>? pubkeys,
        String? ownerPubkey,
      }) {
        final stamp = DateTime.utc(2026);
        return PeopleListSearchResult(
          ownerPubkey: ownerPubkey ?? listOwner,
          list: UserList(
            id: id,
            name: name,
            pubkeys: pubkeys ?? [memberA, memberB],
            createdAt: stamp,
            updatedAt: stamp,
            isEditable: false,
          ),
        );
      }

      VideoFeedSource sourceFor(PeopleListSearchResult followed) =>
          VideoFeedSource.peopleList(
            listId: followed.list.id,
            listName: followed.list.name,
            listOwnerPubkey: followed.ownerPubkey,
          );

      VideoFeedBloc createPeopleBloc({
        SharedPreferences? sharedPreferences,
        String? userPubkey,
        bool signedOut = false,
      }) => VideoFeedBloc(
        videosRepository: mockVideosRepository,
        followRepository: mockFollowRepository,
        curatedListRepository: mockCuratedListRepository,
        peopleListsRepository: peopleListsRepository,
        userPubkey: signedOut ? null : (userPubkey ?? viewer),
        sharedPreferences: sharedPreferences,
      );

      void stubRecommended(List<VideoEvent> videos) {
        when(
          () => mockVideosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((_) async => HomeFeedResult(videos: videos));
      }

      void stubMemberVideos(List<VideoEvent> videos) {
        when(
          () => mockVideosRepository.getVideosByAuthors(
            authorPubkeys: any(named: 'authorPubkeys'),
            limit: any(named: 'limit'),
            until: any(named: 'until'),
          ),
        ).thenAnswer((_) async => videos);
      }

      group('background followed-list freshness', () {
        Future<SharedPreferences> savedPeopleSource() async {
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode_$viewer': sourceFor(followedList())
                .persistenceValue,
          });
          when(
            () => peopleListsRepository.isFollowingList(
              viewerPubkey: viewer,
              ownerPubkey: listOwner,
              listId: 'crew',
            ),
          ).thenAnswer((_) async => true);
          stubRecommended(createTestVideos(1));
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              userPubkey: any(named: 'userPubkey'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(videos: createTestVideos(1)),
          );
          stubMemberVideos(createTestVideos(2));
          return SharedPreferences.getInstance();
        }

        Future<void> start(VideoFeedBloc bloc, {bool forced = false}) async {
          final loaded = bloc.stream.firstWhere(
            (s) => s.status == VideoFeedStatus.success,
          );
          bloc.add(
            VideoFeedStarted(
              mode: forced ? FeedMode.following : FeedMode.forYou,
              forceMode: forced,
            ),
          );
          await loaded;
        }

        test(
          'background refresh does not delay a cached selected list',
          () async {
            final prefs = await savedPeopleSource();
            final pending = Completer<void>();
            bool Function()? canceled;
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenAnswer((_) async => [followedList()]);
            when(
              () => peopleListsRepository.syncFollowedLists(
                viewerPubkey: viewer,
                isCancelled: any(named: 'isCancelled'),
              ),
            ).thenAnswer((invocation) {
              canceled =
                  invocation.namedArguments[#isCancelled] as bool Function();
              return pending.future;
            });
            final bloc = createPeopleBloc(sharedPreferences: prefs);
            await start(bloc);
            expect(bloc.state.source.type, VideoFeedSourceType.peopleList);
            expect(bloc.state.videos, hasLength(2));
            expect(canceled!(), isFalse);
            await bloc.close();
            expect(canceled!(), isTrue);
            pending.complete();
            await pumpEventQueue();
          },
        );

        test('missing copy is recovered in the same Home session', () async {
          final prefs = await savedPeopleSource();
          final bloc = createPeopleBloc(sharedPreferences: prefs);
          addTearDown(bloc.close);
          await start(bloc);
          expect(bloc.state.source.type, VideoFeedSourceType.forYou);
          final recovered = bloc.stream.firstWhere(
            (s) =>
                s.status == VideoFeedStatus.success &&
                s.source.type == VideoFeedSourceType.peopleList,
          );
          followedController.add([followedList()]);
          await recovered;
          expect(bloc.state.videos, hasLength(2));
          expect(
            prefs.getString('selected_feed_mode_$viewer'),
            sourceFor(followedList()).persistenceValue,
          );
        });

        test('explicit visible For You cancels pending restoration', () async {
          final prefs = await savedPeopleSource();
          final bloc = createPeopleBloc(sharedPreferences: prefs);
          addTearDown(bloc.close);
          await start(bloc);
          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.forYou()));
          await pumpEventQueue();
          followedController.add([followedList()]);
          await pumpEventQueue();
          expect(bloc.state.source.type, VideoFeedSourceType.forYou);
          expect(bloc.state.followedPeopleLists, hasLength(1));
          expect(
            prefs.getString('selected_feed_mode_$viewer'),
            FeedMode.forYou.name,
          );
        });

        test('forced campaign source ignores a recovered saved list', () async {
          final prefs = await savedPeopleSource();
          final bloc = createPeopleBloc(sharedPreferences: prefs);
          addTearDown(bloc.close);
          await start(bloc, forced: true);
          followedController.add([followedList()]);
          await pumpEventQueue();
          expect(bloc.state.source.type, VideoFeedSourceType.following);
          expect(
            prefs.getString('selected_feed_mode_$viewer'),
            sourceFor(followedList()).persistenceValue,
          );
        });

        test(
          'startup, explicit refresh and resume refresh followed data',
          () async {
            final prefs = await savedPeopleSource();
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenAnswer((_) async => [followedList()]);
            final bloc = createPeopleBloc(sharedPreferences: prefs);
            addTearDown(bloc.close);
            await start(bloc);
            final refreshed = bloc.stream.firstWhere(
              (s) => s.status == VideoFeedStatus.success,
            );
            bloc.add(const VideoFeedRefreshRequested());
            await refreshed;
            bloc.add(const VideoFeedAutoRefreshRequested());
            await pumpEventQueue();
            verify(
              () => peopleListsRepository.syncFollowedLists(
                viewerPubkey: viewer,
                isCancelled: any(named: 'isCancelled'),
              ),
            ).called(3);
            expect(bloc.state.source.type, VideoFeedSourceType.peopleList);
          },
        );

        test('a source chosen during startup cannot be overwritten', () async {
          final prefs = await savedPeopleSource();
          final read = Completer<List<PeopleListSearchResult>>();
          when(
            () => peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
          ).thenAnswer((_) => read.future);
          final bloc = createPeopleBloc(sharedPreferences: prefs);
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted());
          await pumpEventQueue();
          final selected = bloc.stream.firstWhere(
            (s) => s.status == VideoFeedStatus.success,
          );
          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.forYou()));
          await selected;
          read.complete([followedList()]);
          await pumpEventQueue();
          expect(followedController.hasListener, isTrue);
          final update = followedList(name: 'Updated crew');
          followedController.add([update]);
          await pumpEventQueue();
          expect(bloc.state.followedPeopleLists, [update]);
          expect(bloc.state.source.type, VideoFeedSourceType.forYou);
          expect(
            prefs.getString('selected_feed_mode_$viewer'),
            FeedMode.forYou.name,
          );
        });

        test(
          'a source chosen during startup is not loaded again when startup '
          'resumes',
          () async {
            final prefs = await savedPeopleSource();
            final read = Completer<List<PeopleListSearchResult>>();
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenAnswer((_) => read.future);
            final bloc = createPeopleBloc(sharedPreferences: prefs);
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted());
            await pumpEventQueue();
            final selected = bloc.stream.firstWhere(
              (s) => s.status == VideoFeedStatus.success,
            );
            bloc.add(const VideoFeedSourceChanged(VideoFeedSource.forYou()));
            await selected;
            clearInteractions(mockVideosRepository);

            read.complete([followedList()]);
            await pumpEventQueue();

            verifyNever(
              () => mockVideosRepository.getRecommendedVideos(
                userPubkey: any(named: 'userPubkey'),
                limit: any(named: 'limit'),
                until: any(named: 'until'),
                skipCache: any(named: 'skipCache'),
                revalidate: any(named: 'revalidate'),
              ),
            );
            expect(bloc.state.source, const VideoFeedSource.forYou());
          },
        );
      });

      group('VideoFeedStarted', () {
        test(
          'explicit For You selection replaces unavailable saved list',
          () async {
            final crew = followedList();
            SharedPreferences.setMockInitialValues({
              'selected_feed_mode_$viewer': sourceFor(crew).persistenceValue,
            });
            final prefs = await SharedPreferences.getInstance();
            when(
              () => peopleListsRepository.isFollowingList(
                viewerPubkey: viewer,
                ownerPubkey: listOwner,
                listId: 'crew',
              ),
            ).thenAnswer((_) async => true);
            stubRecommended(createTestVideos(2));
            final bloc = createPeopleBloc(sharedPreferences: prefs);
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted());
            await pumpEventQueue();
            expect(bloc.state.source, const VideoFeedSource.forYou());
            bloc.add(const VideoFeedSourceChanged(VideoFeedSource.forYou()));
            await pumpEventQueue();
            expect(
              prefs.getString('selected_feed_mode_$viewer'),
              FeedMode.forYou.name,
            );
          },
        );
        feedBlocTest(
          'blocking followed list owner removes selector and falls back',
          setUp: () => stubRecommended(createTestVideos(2)),
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: sourceFor(followedList()),
            followedPeopleLists: [followedList()],
            videos: createTestVideos(3),
          ),
          act: (bloc) =>
              bloc.add(VideoFeedBlocklistChanged(blockedPubkey: listOwner)),
          verify: (bloc) {
            expect(bloc.state.followedPeopleLists, isEmpty);
            expect(bloc.state.source, const VideoFeedSource.forYou());
          },
        );

        feedBlocTest(
          'a blocklist read that a newer followed set overtakes is read again',
          setUp: () {
            final stale = Completer<List<PeopleListSearchResult>>();
            var reads = 0;
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenAnswer((_) {
              if (reads++ == 0) return stale.future;
              return Future.value([followedList(id: 'newer')]);
            });
            addTearDown(
              () => stale.isCompleted
                  ? null
                  : stale.complete(const <PeopleListSearchResult>[]),
            );
            staleRead = stale;
          },
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: createTestVideos(3),
          ),
          act: (bloc) async {
            bloc.add(const VideoFeedBlocklistChanged());
            await pumpEventQueue();
            bloc.add(
              VideoFeedFollowedPeopleListsChanged([followedList(id: 'newer')]),
            );
            await pumpEventQueue();
            staleRead.complete([followedList(id: 'stale')]);
            await pumpEventQueue();
          },
          verify: (bloc) {
            expect(
              bloc.state.followedPeopleLists.map((f) => f.list.id),
              equals(['newer']),
            );
          },
        );

        feedBlocTest(
          'does not wait on the followed-list read when no list is saved',
          setUp: () {
            stubRecommended(createTestVideos(2));
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenAnswer(
              (_) => Completer<List<PeopleListSearchResult>>().future,
            );
          },
          build: createPeopleBloc,
          act: (bloc) async {
            bloc.add(const VideoFeedStarted());
            await bloc.stream.firstWhere(
              (state) => state.status == VideoFeedStatus.success,
            );
          },
          verify: (bloc) {
            expect(bloc.state.videos, hasLength(2));
            verifyNever(
              () => peopleListsRepository.readFollowedLists(
                viewerPubkey: any(named: 'viewerPubkey'),
              ),
            );
          },
        );

        feedBlocTest(
          'offers the lists the viewer follows',
          setUp: () => stubRecommended(createTestVideos(2)),
          build: createPeopleBloc,
          act: (bloc) async {
            bloc.add(const VideoFeedStarted());
            await pumpEventQueue();
            followedController.add([followedList()]);
            await pumpEventQueue();
          },
          verify: (bloc) {
            expect(bloc.state.status, equals(VideoFeedStatus.success));
            expect(
              bloc.state.followedPeopleLists.map((f) => f.list.id),
              equals(['crew']),
            );
          },
        );

        feedBlocTest(
          "restores a saved people list and loads its members' videos",
          setUp: () async {
            final crew = followedList();
            SharedPreferences.setMockInitialValues({
              'selected_feed_mode_$viewer': sourceFor(crew).persistenceValue,
            });
            stubMemberVideos(createTestVideos(2));
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenAnswer((_) async => [crew]);
            savedModeBloc = createPeopleBloc(
              sharedPreferences: await SharedPreferences.getInstance(),
            );
          },
          build: () => savedModeBloc,
          act: (bloc) => bloc.add(const VideoFeedStarted()),
          expect: () => [
            isA<VideoFeedBlocState>()
                .having(
                  (s) => s.source.type,
                  'source',
                  VideoFeedSourceType.peopleList,
                )
                .having((s) => s.source.listOwnerPubkey, 'owner', listOwner)
                .having((s) => s.feedContextTitle, 'title', 'Crew'),
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.success)
                .having((s) => s.videos, 'videos', hasLength(2))
                .having((s) => s.hasMore, 'hasMore', isTrue),
          ],
          verify: (_) {
            verify(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: [memberA, memberB],
              ),
            ).called(1);
          },
        );

        feedBlocTest(
          'falls back to For You when the saved people list is no longer '
          'followed',
          setUp: () async {
            SharedPreferences.setMockInitialValues({
              'selected_feed_mode_$viewer': sourceFor(followedList())
                  .persistenceValue,
            });
            stubRecommended(createTestVideos(2));
            savedModeBloc = createPeopleBloc(
              sharedPreferences: await SharedPreferences.getInstance(),
            );
          },
          build: () => savedModeBloc,
          act: (bloc) => bloc.add(const VideoFeedStarted()),
          verify: (bloc) async {
            expect(bloc.state.source, equals(const VideoFeedSource.forYou()));
            expect(bloc.state.status, equals(VideoFeedStatus.success));
            verifyNever(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: any(named: 'authorPubkeys'),
                limit: any(named: 'limit'),
                until: any(named: 'until'),
              ),
            );
            // The follow itself is gone, so the fallback is the new
            // preference, as it is for an unsubscribed video list.
            verify(
              () => peopleListsRepository.isFollowingList(
                viewerPubkey: viewer,
                ownerPubkey: listOwner,
                listId: 'crew',
              ),
            ).called(1);
            final prefs = await SharedPreferences.getInstance();
            expect(
              prefs.getString('selected_feed_mode_$viewer'),
              equals(FeedMode.forYou.name),
            );
          },
        );

        feedBlocTest(
          'keeps the stored people list while its copy is not held yet',
          setUp: () async {
            // After "Reset app data" the follow survives but its copy is
            // gone until the next relay sync, so the read leaves it out.
            final crew = followedList();
            SharedPreferences.setMockInitialValues({
              'selected_feed_mode_$viewer': sourceFor(crew).persistenceValue,
            });
            stubRecommended(createTestVideos(2));
            when(
              () => peopleListsRepository.isFollowingList(
                viewerPubkey: viewer,
                ownerPubkey: listOwner,
                listId: 'crew',
              ),
            ).thenAnswer((_) async => true);
            savedModeBloc = createPeopleBloc(
              sharedPreferences: await SharedPreferences.getInstance(),
            );
          },
          build: () => savedModeBloc,
          act: (bloc) => bloc.add(const VideoFeedStarted()),
          verify: (bloc) async {
            expect(bloc.state.source, equals(const VideoFeedSource.forYou()));
            expect(bloc.state.status, equals(VideoFeedStatus.success));
            final prefs = await SharedPreferences.getInstance();
            expect(
              prefs.getString('selected_feed_mode_$viewer'),
              equals(sourceFor(followedList()).persistenceValue),
            );
          },
        );

        feedBlocTest(
          'still loads Home when the follows cannot be read',
          setUp: () {
            stubRecommended(createTestVideos(2));
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenThrow(Exception('box will not open'));
          },
          build: createPeopleBloc,
          act: (bloc) => bloc.add(const VideoFeedStarted()),
          verify: (bloc) {
            expect(bloc.state.status, equals(VideoFeedStatus.success));
            expect(bloc.state.videos, hasLength(2));
            expect(bloc.state.followedPeopleLists, isEmpty);
          },
        );

        feedBlocTest(
          'keeps the stored people list when the follows cannot be read',
          setUp: () async {
            SharedPreferences.setMockInitialValues({
              'selected_feed_mode_$viewer': sourceFor(followedList())
                  .persistenceValue,
            });
            stubRecommended(createTestVideos(2));
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenThrow(Exception('box will not open'));
            savedModeBloc = createPeopleBloc(
              sharedPreferences: await SharedPreferences.getInstance(),
            );
          },
          build: () => savedModeBloc,
          act: (bloc) => bloc.add(const VideoFeedStarted()),
          verify: (bloc) async {
            // Unknown is not "unfollowed": Home shows For You this session
            // and the selection is still there for the next launch.
            expect(bloc.state.source, equals(const VideoFeedSource.forYou()));
            expect(bloc.state.status, equals(VideoFeedStatus.success));
            verifyNever(
              () => peopleListsRepository.isFollowingList(
                viewerPubkey: any(named: 'viewerPubkey'),
                ownerPubkey: any(named: 'ownerPubkey'),
                listId: any(named: 'listId'),
              ),
            );
            final prefs = await SharedPreferences.getInstance();
            expect(
              prefs.getString('selected_feed_mode_$viewer'),
              equals(sourceFor(followedList()).persistenceValue),
            );
          },
        );

        for (final thrown in <Object>[
          StateError('box will not open'),
          _UnopenableBoxError(),
        ]) {
          feedBlocTest(
            'still loads Home when restoring a saved list and the read throws '
            '${thrown.runtimeType}, leaving the observer to decide whether '
            'it is reportable',
            setUp: () async {
              SharedPreferences.setMockInitialValues({
                'selected_feed_mode_$viewer': sourceFor(
                  followedList(),
                ).persistenceValue,
              });
              stubRecommended(createTestVideos(2));
              when(
                () => peopleListsRepository.readFollowedLists(
                  viewerPubkey: viewer,
                ),
              ).thenThrow(thrown);
              savedModeBloc = createPeopleBloc(
                sharedPreferences: await SharedPreferences.getInstance(),
              );
            },
            build: () => savedModeBloc,
            act: (bloc) => bloc.add(const VideoFeedStarted()),
            errors: () => [same(thrown)],
            verify: (bloc) {
              expect(bloc.state.status, equals(VideoFeedStatus.success));
              expect(bloc.state.videos, hasLength(2));
              expect(bloc.state.followedPeopleLists, isEmpty);
            },
          );
        }

        feedBlocTest(
          'reads no follows for a signed-out viewer',
          setUp: () => stubRecommended(createTestVideos(2)),
          build: () => createPeopleBloc(signedOut: true),
          act: (bloc) => bloc.add(const VideoFeedStarted()),
          verify: (bloc) {
            expect(bloc.state.status, equals(VideoFeedStatus.success));
            verifyNever(
              () => peopleListsRepository.readFollowedLists(
                viewerPubkey: any(named: 'viewerPubkey'),
              ),
            );
            verifyNever(
              () => peopleListsRepository.watchFollowedLists(
                viewerPubkey: any(named: 'viewerPubkey'),
              ),
            );
          },
        );

        feedBlocTest(
          'a follow made while Home is alive reaches the menu',
          setUp: () => stubRecommended(createTestVideos(2)),
          build: createPeopleBloc,
          act: (bloc) async {
            bloc.add(const VideoFeedStarted());
            await pumpEventQueue();
            followedController.add([followedList()]);
            await pumpEventQueue();
          },
          verify: (bloc) {
            expect(
              bloc.state.followedPeopleLists.map((f) => f.list.name),
              equals(['Crew']),
            );
            expect(bloc.state.source, equals(const VideoFeedSource.forYou()));
          },
        );
      });

      group('VideoFeedSourceChanged', () {
        feedBlocTest(
          "loads the selected list's members, newest page first",
          setUp: () => stubMemberVideos(createTestVideos(3)),
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: createTestVideos(1),
            followedPeopleLists: [followedList()],
          ),
          act: (bloc) =>
              bloc.add(VideoFeedSourceChanged(sourceFor(followedList()))),
          expect: () => [
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.loading)
                .having(
                  (s) => s.source.type,
                  'source',
                  VideoFeedSourceType.peopleList,
                ),
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.success)
                .having((s) => s.videos, 'videos', hasLength(3))
                .having((s) => s.hasMore, 'hasMore', isTrue),
          ],
          verify: (_) {
            verify(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: [memberA, memberB],
              ),
            ).called(1);
          },
        );

        feedBlocTest(
          'asks for nobody when the selected list is not followed',
          setUp: () => stubMemberVideos(const []),
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: createTestVideos(1),
          ),
          act: (bloc) =>
              bloc.add(VideoFeedSourceChanged(sourceFor(followedList()))),
          verify: (bloc) {
            expect(bloc.state.isEmpty, isTrue);
            verify(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: const [],
              ),
            ).called(1);
          },
        );
      });

      group('VideoFeedLoadMoreRequested', () {
        feedBlocTest(
          'pages backwards from the oldest loaded video',
          setUp: () => stubMemberVideos(
            createTestVideos(2, startTimestamp: 900, idPrefix: 'older'),
          ),
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: sourceFor(followedList()),
            followedPeopleLists: [followedList()],
            videos: createTestVideos(3, startTimestamp: 1000),
          ),
          act: (bloc) => bloc.add(const VideoFeedLoadMoreRequested()),
          verify: (bloc) {
            expect(bloc.state.videos, hasLength(5));
            expect(bloc.state.isLoadingMore, isFalse);
            verify(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: [memberA, memberB],
                until: 998,
              ),
            ).called(1);
          },
        );
      });

      group('VideoFeedFollowedPeopleListsChanged', () {
        for (final unfollow in [true, false]) {
          for (final refreshingMembers in [true, false]) {
            late Completer<List<VideoEvent>> staleFetch;
            late Completer<void> fetchStarted;
            feedBlocTest(
              '${unfollow ? 'unfollowing' : 'replacing members'} during '
              '${refreshingMembers ? 'a membership reload' : 'a refresh'} '
              'discards the old result',
              setUp: () {
                staleFetch = Completer<List<VideoEvent>>();
                fetchStarted = Completer<void>();
                var requests = 0;
                when(
                  () => mockVideosRepository.getVideosByAuthors(
                    authorPubkeys: any(named: 'authorPubkeys'),
                    limit: any(named: 'limit'),
                    until: any(named: 'until'),
                  ),
                ).thenAnswer((_) {
                  if (requests++ == 0) {
                    fetchStarted.complete();
                    return staleFetch.future;
                  }
                  return Future.value(createTestVideos(2, idPrefix: 'fresh'));
                });
                stubRecommended(createTestVideos(2, idPrefix: 'fresh'));
              },
              build: createPeopleBloc,
              seed: () => VideoFeedBlocState(
                status: VideoFeedStatus.success,
                source: sourceFor(followedList()),
                followedPeopleLists: [followedList()],
                videos: createTestVideos(1),
              ),
              act: (bloc) async {
                bloc.add(
                  refreshingMembers
                      ? VideoFeedFollowedPeopleListsChanged([
                          followedList(pubkeys: [memberA]),
                        ])
                      : const VideoFeedRefreshRequested(),
                );
                await fetchStarted.future;
                bloc.add(
                  VideoFeedFollowedPeopleListsChanged(
                    unfollow
                        ? []
                        : [
                            followedList(pubkeys: [memberB]),
                          ],
                  ),
                );
                await bloc.stream.firstWhere(
                  (state) =>
                      state.status == VideoFeedStatus.success &&
                      state.videos.firstOrNull?.id == 'fresh-0',
                );
                staleFetch.complete(createTestVideos(1, idPrefix: 'stale'));
                await pumpEventQueue();
              },
              verify: (bloc) {
                expect(bloc.state.videos.map((video) => video.id), [
                  'fresh-0',
                  'fresh-1',
                ]);
                expect(
                  bloc.state.source.type,
                  unfollow
                      ? VideoFeedSourceType.forYou
                      : VideoFeedSourceType.peopleList,
                );
                if (!unfollow) {
                  expect(bloc.state.selectedPeopleList!.list.pubkeys, [
                    memberB,
                  ]);
                }
              },
            );
          }
        }

        test(
          'unfollow invalidates stale work before the follow check completes',
          () async {
            final fetchStarted = Completer<void>();
            final staleFetch = Completer<List<VideoEvent>>();
            final followCheckStarted = Completer<void>();
            final followCheck = Completer<bool>();
            when(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: any(named: 'authorPubkeys'),
                limit: any(named: 'limit'),
                until: any(named: 'until'),
              ),
            ).thenAnswer((_) {
              fetchStarted.complete();
              return staleFetch.future;
            });
            when(
              () => peopleListsRepository.isFollowingList(
                viewerPubkey: viewer,
                ownerPubkey: listOwner,
                listId: 'crew',
              ),
            ).thenAnswer((_) {
              followCheckStarted.complete();
              return followCheck.future;
            });
            stubRecommended(createTestVideos(2, idPrefix: 'fresh'));
            final bloc = createPeopleBloc();
            addTearDown(bloc.close);
            addTearDown(() {
              if (!followCheck.isCompleted) followCheck.complete(false);
              if (!staleFetch.isCompleted) staleFetch.complete([]);
            });
            bloc.emit(
              VideoFeedBlocState(
                status: VideoFeedStatus.success,
                source: sourceFor(followedList()),
                followedPeopleLists: [followedList()],
                videos: createTestVideos(1),
              ),
            );
            bloc.add(const VideoFeedRefreshRequested());
            await fetchStarted.future;
            final generation = bloc.state.coordination.loadGeneration;
            bloc.add(const VideoFeedFollowedPeopleListsChanged([]));
            await followCheckStarted.future;
            staleFetch.complete(createTestVideos(1, idPrefix: 'stale'));
            await pumpEventQueue();
            expect(bloc.state.videos, isEmpty);
            expect(
              bloc.state.coordination.loadGeneration,
              greaterThan(generation),
            );
            followCheck.complete(false);
            await bloc.stream.firstWhere(
              (state) =>
                  state.source.type == VideoFeedSourceType.forYou &&
                  state.status == VideoFeedStatus.success,
            );
            expect(bloc.state.videos.first.id, 'fresh-0');
          },
        );

        test(
          'observes an unfollow while the restored feed is still loading',
          () async {
            final list = followedList();
            SharedPreferences.setMockInitialValues({
              'selected_feed_mode_$viewer': sourceFor(list).persistenceValue,
            });
            when(
              () =>
                  peopleListsRepository.readFollowedLists(viewerPubkey: viewer),
            ).thenAnswer((_) async => [list]);
            final fetchStarted = Completer<void>();
            final staleFetch = Completer<List<VideoEvent>>();
            when(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: any(named: 'authorPubkeys'),
                limit: any(named: 'limit'),
                until: any(named: 'until'),
              ),
            ).thenAnswer((_) {
              fetchStarted.complete();
              return staleFetch.future;
            });
            stubRecommended(createTestVideos(2, idPrefix: 'fresh'));
            final bloc = createPeopleBloc(
              sharedPreferences: await SharedPreferences.getInstance(),
            );
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted());
            await fetchStarted.future;

            followedController.add(const []);
            await bloc.stream.firstWhere(
              (state) =>
                  state.source.type == VideoFeedSourceType.forYou &&
                  state.status == VideoFeedStatus.success,
            );
            staleFetch.complete(createTestVideos(1, idPrefix: 'stale'));
            await pumpEventQueue();

            expect(bloc.state.videos.first.id, 'fresh-0');
            expect(bloc.state.source.type, VideoFeedSourceType.forYou);
          },
        );

        feedBlocTest(
          'adds a followed list to the menu without reloading another feed',
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: createTestVideos(3),
          ),
          act: (bloc) => bloc.add(
            VideoFeedFollowedPeopleListsChanged([followedList()]),
          ),
          expect: () => [
            isA<VideoFeedBlocState>()
                .having((s) => s.followedPeopleLists, 'lists', hasLength(1))
                .having((s) => s.status, 'status', VideoFeedStatus.success)
                .having((s) => s.videos, 'videos', hasLength(3)),
          ],
        );

        feedBlocTest(
          'ignores a set equal to the one it already holds',
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: createTestVideos(3),
            followedPeopleLists: [followedList()],
          ),
          act: (bloc) => bloc.add(
            VideoFeedFollowedPeopleListsChanged([followedList()]),
          ),
          expect: () => const <VideoFeedBlocState>[],
        );

        feedBlocTest(
          'falls back to For You when the selected list is unfollowed',
          setUp: () async {
            SharedPreferences.setMockInitialValues({});
            stubRecommended(createTestVideos(2));
            savedModeBloc = createPeopleBloc(
              sharedPreferences: await SharedPreferences.getInstance(),
            );
          },
          build: () => savedModeBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: sourceFor(followedList()),
            followedPeopleLists: [followedList()],
            videos: createTestVideos(3),
          ),
          act: (bloc) =>
              bloc.add(const VideoFeedFollowedPeopleListsChanged([])),
          expect: () => [
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.loading)
                .having(
                  (s) => s.source.type,
                  'source',
                  VideoFeedSourceType.peopleList,
                )
                .having((s) => s.followedPeopleLists, 'lists', isEmpty)
                .having((s) => s.videos, 'videos', isEmpty),
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.loading)
                .having(
                  (s) => s.source,
                  'source',
                  const VideoFeedSource.forYou(),
                )
                .having((s) => s.followedPeopleLists, 'lists', isEmpty),
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.success)
                .having((s) => s.videos, 'videos', hasLength(2)),
          ],
          verify: (_) async {
            final prefs = await SharedPreferences.getInstance();
            expect(
              prefs.getString('selected_feed_mode_$viewer'),
              equals(FeedMode.forYou.name),
            );
          },
        );

        feedBlocTest(
          'still falls back to For You when the fallback cannot be saved',
          setUp: () async {
            final platform = SharedPreferencesStorePlatform.instance;
            addTearDown(() {
              SharedPreferences.setMockInitialValues({});
              SharedPreferencesStorePlatform.instance = platform;
            });
            // Resets the cached SharedPreferences instance, which a store
            // assigned alone would not reach.
            SharedPreferences.setMockInitialValues({});
            SharedPreferencesStorePlatform.instance =
                _RefusingPreferencesStore();
            stubRecommended(createTestVideos(2));
            savedModeBloc = createPeopleBloc(
              sharedPreferences: await SharedPreferences.getInstance(),
            );
          },
          build: () => savedModeBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: sourceFor(followedList()),
            followedPeopleLists: [followedList()],
            videos: createTestVideos(3),
          ),
          act: (bloc) =>
              bloc.add(const VideoFeedFollowedPeopleListsChanged([])),
          verify: (bloc) {
            expect(bloc.state.source, const VideoFeedSource.forYou());
            expect(bloc.state.status, VideoFeedStatus.success);
            expect(bloc.state.videos, hasLength(2));
          },
        );

        test(
          'an unfollow that arrives during an explicit source change waits '
          'for it',
          () async {
            final platform = SharedPreferencesStorePlatform.instance;
            addTearDown(() {
              SharedPreferences.setMockInitialValues({});
              SharedPreferencesStorePlatform.instance = platform;
            });
            SharedPreferences.setMockInitialValues({});
            final storage = _GatedWrites({
              'flutter.selected_feed_mode_$viewer': sourceFor(
                followedList(),
              ).persistenceValue,
            });
            SharedPreferencesStorePlatform.instance = storage;
            final prefs = await SharedPreferences.getInstance();
            when(
              () => peopleListsRepository.readFollowedLists(
                viewerPubkey: viewer,
              ),
            ).thenAnswer((_) async => [followedList()]);
            stubMemberVideos(createTestVideos(2));
            when(
              () => mockVideosRepository.getNewVideos(
                limit: any(named: 'limit'),
                until: any(named: 'until'),
                skipCache: any(named: 'skipCache'),
                revalidate: any(named: 'revalidate'),
              ),
            ).thenAnswer(
              (_) async => HomeFeedResult(videos: createTestVideos(2)),
            );
            final bloc = createPeopleBloc(sharedPreferences: prefs);
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted());
            await pumpEventQueue();
            expect(bloc.state.source.type, VideoFeedSourceType.peopleList);

            storage.holdNextWrite();
            bloc.add(const VideoFeedSourceChanged(VideoFeedSource.newVideos()));
            await pumpEventQueue();
            followedController.add(const []);
            await pumpEventQueue();
            storage.release();
            await pumpEventQueue();

            expect(bloc.state.source, const VideoFeedSource.newVideos());
            expect(bloc.state.followedPeopleLists, isEmpty);
            expect(
              prefs.getString('selected_feed_mode_$viewer'),
              FeedMode.latest.name,
            );
          },
        );

        feedBlocTest(
          'keeps the saved selection when its cached copy disappears',
          setUp: () async {
            SharedPreferences.setMockInitialValues({
              'selected_feed_mode_$viewer': sourceFor(followedList())
                  .persistenceValue,
            });
            when(
              () => peopleListsRepository.isFollowingList(
                viewerPubkey: viewer,
                ownerPubkey: listOwner,
                listId: 'crew',
              ),
            ).thenAnswer((_) async => true);
            stubRecommended(createTestVideos(2));
            savedModeBloc = createPeopleBloc(
              sharedPreferences: await SharedPreferences.getInstance(),
            );
          },
          build: () => savedModeBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: sourceFor(followedList()),
            followedPeopleLists: [followedList()],
            videos: createTestVideos(3),
          ),
          act: (bloc) =>
              bloc.add(const VideoFeedFollowedPeopleListsChanged([])),
          verify: (bloc) async {
            expect(bloc.state.source, const VideoFeedSource.forYou());
            expect(bloc.state.status, VideoFeedStatus.success);
            final prefs = await SharedPreferences.getInstance();
            expect(
              prefs.getString('selected_feed_mode_$viewer'),
              sourceFor(followedList()).persistenceValue,
            );
          },
        );

        feedBlocTest(
          'reloads the selected list when its members change',
          setUp: () => stubMemberVideos(createTestVideos(4)),
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: sourceFor(followedList()),
            followedPeopleLists: [followedList()],
            videos: createTestVideos(3),
          ),
          act: (bloc) => bloc.add(
            VideoFeedFollowedPeopleListsChanged([
              followedList(pubkeys: [memberA]),
            ]),
          ),
          expect: () => [
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.loading)
                .having(
                  (s) => s.source.type,
                  'source',
                  VideoFeedSourceType.peopleList,
                ),
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.success)
                .having((s) => s.videos, 'videos', hasLength(4)),
          ],
          verify: (_) {
            verify(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: [memberA],
              ),
            ).called(1);
          },
        );

        feedBlocTest(
          'keeps playing when the selected list is only renamed',
          build: createPeopleBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: sourceFor(followedList()),
            followedPeopleLists: [followedList()],
            videos: createTestVideos(3),
          ),
          act: (bloc) => bloc.add(
            VideoFeedFollowedPeopleListsChanged([
              followedList(name: 'Crew, renamed'),
            ]),
          ),
          expect: () => [
            isA<VideoFeedBlocState>()
                .having((s) => s.status, 'status', VideoFeedStatus.success)
                .having((s) => s.videos, 'videos', hasLength(3))
                .having(
                  (s) => s.selectedPeopleList?.list.name,
                  'name',
                  'Crew, renamed',
                ),
          ],
          verify: (_) {
            verifyNever(
              () => mockVideosRepository.getVideosByAuthors(
                authorPubkeys: any(named: 'authorPubkeys'),
                limit: any(named: 'limit'),
                until: any(named: 'until'),
              ),
            );
          },
        );
      });

      group('close', () {
        test('stops listening for follows', () async {
          stubRecommended(createTestVideos(2));
          final bloc = createPeopleBloc()..add(const VideoFeedStarted());
          await pumpEventQueue();
          expect(followedController.hasListener, isTrue);

          await bloc.close();

          expect(followedController.hasListener, isFalse);
        });
      });
    });

    group('close', () {
      test('does not throw when stream emits after close', () async {
        final videos = createTestVideos(pageSize);

        when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
        when(
          () => mockVideosRepository.getHomeFeedVideos(
            authors: any(named: 'authors'),
            videoRefs: any(named: 'videoRefs'),
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer((_) async => HomeFeedResult(videos: videos));

        final followingSubscribed = Completer<void>();
        final curatedListsSubscribed = Completer<void>();
        followingController.onListen = () {
          if (!followingSubscribed.isCompleted) {
            followingSubscribed.complete();
          }
        };
        curatedListsController.onListen = () {
          if (!curatedListsSubscribed.isCompleted) {
            curatedListsSubscribed.complete();
          }
        };
        final bloc = createBloc();
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.following));
        await Future.wait([
          followingSubscribed.future,
          curatedListsSubscribed.future,
        ]).timeout(
          const Duration(seconds: 5),
          onTimeout: () => fail('bloc never subscribed to both streams'),
        );
        expect(bloc.state.status, VideoFeedStatus.success);
        expect(bloc.state.videos, videos);

        expect(followingController.hasListener, isTrue);
        expect(curatedListsController.hasListener, isTrue);

        await bloc.close();
        expect(followingController.hasListener, isFalse);
        expect(curatedListsController.hasListener, isFalse);

        // After closing, stream events should not cause errors
        expect(() => followingController.add(['a']), returnsNormally);
        expect(
          () => curatedListsController.add([createTestList()]),
          returnsNormally,
        );
        await pumpEventQueue();
      });
    });

    group('feed performance tracking', () {
      late _MockFeedPerformanceTracker mockTracker;
      late FeedLoadHandle feedLoad;

      setUp(() {
        mockTracker = _MockFeedPerformanceTracker();
        feedLoad = FeedPerformanceTracker(
          sink: const NoOpAnalyticsEventSink(),
        ).startFeedLoad('test');
        when(() => mockTracker.startFeedLoad(any())).thenReturn(feedLoad);
      });

      VideoFeedBloc createBlocWithTracker() => VideoFeedBloc(
        videosRepository: mockVideosRepository,
        followRepository: mockFollowRepository,
        curatedListRepository: mockCuratedListRepository,
        feedTracker: mockTracker,
      );

      feedBlocTest(
        'calls startFeedLoad on VideoFeedStarted',
        setUp: () {
          final videos = createTestVideos(3);
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBlocWithTracker,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        verify: (_) {
          verify(() => mockTracker.startFeedLoad('following')).called(1);
        },
      );

      feedBlocTest(
        'records first-visible and fresh-result milestones on success',
        setUp: () {
          final videos = createTestVideos(3);
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer(
            (_) async => HomeFeedResult(
              videos: videos,
              followingPageCount: 2,
            ),
          );
        },
        build: createBlocWithTracker,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        verify: (_) {
          verify(
            () => mockTracker.markFirstVideosReceived(feedLoad, 3),
          ).called(1);
          verify(
            () => mockTracker.markFirstVisibleContent(
              feedLoad,
              3,
              servedFromCache: false,
            ),
          ).called(1);
          verify(
            () => mockTracker.markFreshResultCompleted(
              feedLoad,
              3,
              followingPageCount: 2,
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'calls trackFeedError on failure',
        setUp: () {
          when(() => mockFollowRepository.followingPubkeys).thenReturn(['a']);
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenThrow(Exception('Network error'));
        },
        build: createBlocWithTracker,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        verify: (_) {
          verify(
            () => mockTracker.trackFeedError(
              'following',
              errorType: 'load_failed',
              errorMessage: any(named: 'errorMessage'),
            ),
          ).called(1);
          verifyNever(
            () => mockTracker.markFirstVideosReceived(feedLoad, any()),
          );
          verifyNever(
            () => mockTracker.markFreshResultCompleted(feedLoad, any()),
          );
        },
      );

      feedBlocTest(
        'uses New Videos feed type for legacy latest mode',
        setUp: () {
          final videos = createTestVideos(3);
          when(
            () => mockVideosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));
        },
        build: createBlocWithTracker,
        act: (bloc) => bloc.add(const VideoFeedStarted(mode: FeedMode.latest)),
        verify: (_) {
          verify(() => mockTracker.startFeedLoad('latest')).called(1);
          verify(
            () => mockTracker.markFirstVideosReceived(feedLoad, 3),
          ).called(1);
          verify(
            () => mockTracker.markFreshResultCompleted(feedLoad, 3),
          ).called(1);
        },
      );
    });

    group('cache-first home feed', () {
      setUp(stubConfirmedFollowingReadiness);
      late _MockHomeFeedCache mockCache;
      late SharedPreferences sharedPreferences;
      late StreamController<List<String>> cacheFollowingController;
      late StreamController<List<CuratedList>> cacheCuratedListsController;

      setUpAll(() {
        registerFallbackValue(_FakeSharedPreferences());
        registerFallbackValue(<VideoEvent>[]);
      });

      setUp(() async {
        mockCache = _MockHomeFeedCache();
        SharedPreferences.setMockInitialValues({});
        sharedPreferences = await SharedPreferences.getInstance();
        cacheFollowingController = StreamController<List<String>>.broadcast();
        cacheCuratedListsController =
            StreamController<List<CuratedList>>.broadcast();

        when(
          () => mockFollowRepository.followingStream,
        ).thenAnswer((_) => cacheFollowingController.stream);
        when(() => mockFollowRepository.followingPubkeys).thenReturn([]);
        when(
          () => mockCuratedListRepository.subscribedListsStream,
        ).thenAnswer((_) => cacheCuratedListsController.stream);

        // Default passthrough so existing cache tests keep working. Individual
        // tests can override this stub to exercise the filter behavior.
        when(
          () => mockVideosRepository.applyContentPreferences(any()),
        ).thenAnswer(
          (invocation) =>
              invocation.positionalArguments.first as List<VideoEvent>,
        );

        // Default cache stubs: empty cache, no-op writes. Tests override the
        // reads to exercise the serve / splice / restore paths.
        when(
          () => mockCache.readVideos(
            pubkey: any(named: 'pubkey'),
            mode: any(named: 'mode'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => mockCache.writeVideos(
            pubkey: any(named: 'pubkey'),
            mode: any(named: 'mode'),
            videos: any(named: 'videos'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => mockCache.clearVideos(
            pubkey: any(named: 'pubkey'),
            mode: any(named: 'mode'),
          ),
        ).thenAnswer((_) async {});
      });

      tearDown(() => cacheFollowingController.close());
      tearDown(() => cacheCuratedListsController.close());

      VideoFeedBloc createBlocWithCache() => VideoFeedBloc(
        videosRepository: mockVideosRepository,
        followRepository: mockFollowRepository,
        curatedListRepository: mockCuratedListRepository,
        sharedPreferences: sharedPreferences,
        homeFeedCache: mockCache,
      );

      void stubFollowingFetch(List<VideoEvent> videos) {
        when(
          () => mockVideosRepository.getHomeFeedVideos(
            authors: any(named: 'authors'),
            videoRefs: any(named: 'videoRefs'),
            userPubkey: any(named: 'userPubkey'),
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer((_) async => HomeFeedResult(videos: videos));
      }

      for (final (duplicateOutcome, alreadyPaging) in [
        ('holder failure', false),
        ('pager failure', false),
        ('badge success', false),
        ('pager failure', true),
        ('badge success', true),
      ]) {
        test(
          'cursorless cached-window pagination cannot replace a committed badge snapshot: $duplicateOutcome, already paging $alreadyPaging',
          () async {
            when(
              () => mockCache.readVideos(
                pubkey: any(named: 'pubkey'),
                mode: any(named: 'mode'),
              ),
            ).thenAnswer((_) async => createTestVideos(2, idPrefix: 'cached'));
            when(() => mockFollowRepository.followingPubkeys)
                .thenReturn(['1' * 64]);
            stubFollowingFetch([createTestVideo('direct-fallback')]);
            final firstHolders = Completer<Iterable<String>>();
            final duplicateHolders = Completer<Iterable<String>>();
            final duplicatePage = Completer<List<VideoEvent>>();
            final firstPager = _MockBadgeVideoPager();
            final duplicatePager = _MockBadgeVideoPager();
            var holderReads = 0;
            var firstPages = 0;
            when(
              () => mockVideosRepository.createBadgeVideoPager(
                any(),
                hideSeen: true,
              ),
            ).thenAnswer(
              (call) =>
                  (call.positionalArguments.single as Iterable<String>)
                      .contains('2' * 64)
                  ? firstPager
                  : duplicatePager,
            );
            when(firstPager.loadMore).thenAnswer(
              (_) async => [
                createTestVideo(
                  ++firstPages == 1 ? 'visible-first' : 'visible-second',
                ),
              ],
            );
            when(() => firstPager.hasMore).thenAnswer((_) => firstPages < 2);
            when(duplicatePager.loadMore).thenAnswer((_) async {
              if (alreadyPaging) return duplicatePage.future;
              if (duplicateOutcome == 'pager failure') {
                throw Exception('duplicate pager failed');
              }
              return [createTestVideo('unshown-first')];
            });
            when(() => duplicatePager.hasMore).thenReturn(true);
            final bloc = VideoFeedBloc(
              videosRepository: mockVideosRepository,
              followRepository: mockFollowRepository,
              curatedListRepository: mockCuratedListRepository,
              sharedPreferences: sharedPreferences,
              homeFeedCache: mockCache,
              badgeAuthors: () => holderReads++ == 0
                  ? firstHolders.future
                  : duplicateHolders.future,
            );
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted(mode: FeedMode.following));
            await pumpEventQueue();
            expect(bloc.state.videos.map((v) => v.id), [
              'cached-0',
              'cached-1',
            ]);
            expect(bloc.state.paginationCursor, isNull);
            expect(bloc.state.hasMore, isTrue);
            bloc.add(const VideoFeedLoadMoreRequested());
            await pumpEventQueue();
            expect(holderReads, 2);
            if (alreadyPaging) {
              duplicateHolders.complete(['3' * 64]);
              await pumpEventQueue();
            }
            firstHolders.complete(['2' * 64]);
            await pumpEventQueue();
            expect(bloc.state.videos.map((v) => v.id), [
              'cached-0',
              'cached-1',
              'visible-first',
            ]);
            expect(bloc.state.paginationCursor, 'badge-following');
            if (alreadyPaging) {
              if (duplicateOutcome == 'pager failure') {
                duplicatePage.completeError(
                  Exception('duplicate pager failed'),
                );
              } else {
                duplicatePage.complete([createTestVideo('unshown-first')]);
              }
            } else if (duplicateOutcome == 'holder failure') {
              duplicateHolders.completeError(
                Exception('duplicate holder read failed'),
              );
            } else {
              duplicateHolders.complete(['3' * 64]);
            }
            await pumpEventQueue();
            bloc.add(const VideoFeedLoadMoreRequested());
            await pumpEventQueue();
            expect(
              {
                'visibleIds': bloc.state.videos.map((v) => v.id).toList(),
                'visiblePagerPages': firstPages,
              },
              {
                'visibleIds': [
                  'cached-0',
                  'cached-1',
                  'visible-first',
                  'visible-second',
                ],
                'visiblePagerPages': 2,
              },
            );
          },
        );
      }

      feedBlocTest(
        'serves cached videos then splices fresh after the active video',
        setUp: () {
          when(
            () => mockCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).thenAnswer((_) async => createTestVideos(5, idPrefix: 'cached'));
          stubFollowingFetch(createTestVideos(3, idPrefix: 'fresh'));
        },
        build: createBlocWithCache,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          // Cached window served instantly at index 0.
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'cached count', 5)
              .having((s) => s.currentIndex, 'served index', 0)
              .having((s) => s.videos.first.id, 'first cached id', 'cached-0'),
          // Splice: keep [0 .. currentIndex + 1] (cached-0, cached-1) then
          // fresh, so fresh appears right after the active video:
          // [cached-0, cached-1, fresh-0, fresh-1, fresh-2].
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'spliced count', 5)
              .having((s) => s.videos[0].id, 'kept head id', 'cached-0')
              .having((s) => s.videos[1].id, 'kept lookahead id', 'cached-1')
              .having((s) => s.videos[2].id, 'first fresh id', 'fresh-0'),
        ],
        verify: (_) {
          verify(
            () => mockCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'serves a cached Following window without the New-feed creator limit',
        setUp: () {
          when(
            () => mockCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).thenAnswer(
            (_) async => createTestVideos(
              3,
              idPrefix: 'cached',
            ).map((video) => video.copyWith(pubkey: '1' * 64)).toList(),
          );
          stubFollowingFetch(createTestVideos(3, idPrefix: 'fresh'));
        },
        build: createBlocWithCache,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'cached count', 3),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'spliced count', 5),
        ],
      );

      feedBlocTest(
        'serves cached For You then refreshes (supersedes #3861 exclusion)',
        setUp: () {
          when(
            () => mockCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).thenAnswer((_) async => createTestVideos(2, idPrefix: 'cached'));
          when(
            () => mockVideosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer(
            (_) async =>
                HomeFeedResult(videos: createTestVideos(3, idPrefix: 'rec')),
          );
        },
        build: createBlocWithCache,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          const VideoFeedBlocState(),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'cached count', 2)
              .having((s) => s.videos.first.id, 'first cached id', 'cached-0'),
          isA<VideoFeedBlocState>()
              .having((s) => s.videos.length, 'spliced count', 5)
              .having((s) => s.videos[2].id, 'first fresh id', 'rec-0'),
        ],
        verify: (_) {
          verify(
            () => mockCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).called(1);
        },
      );

      feedBlocTest(
        'replaces wholesale when no cache exists',
        setUp: () => stubFollowingFetch(createTestVideos(3)),
        build: createBlocWithCache,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'count', 3),
        ],
      );

      feedBlocTest(
        'keeps cached data visible when the network fails',
        setUp: () {
          when(
            () => mockCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).thenAnswer((_) async => createTestVideos(2, idPrefix: 'cached'));
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenThrow(Exception('network error'));
        },
        build: createBlocWithCache,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'cached count', 2),
          // No failure state — cached data stays visible.
        ],
      );

      feedBlocTest(
        'does not serve cache for a subscribed list source',
        setUp: () async {
          final list = createTestList().copyWith(
            pubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            isPublic: true,
          );
          latestCuratedSnapshot = CuratedListSubscriptionSnapshot(
            lists: [list],
            isComplete: true,
          );
          when(() => mockCuratedListRepository.getSubscribedLists())
              .thenReturn(latestCuratedSnapshot.lists);
          SharedPreferences.setMockInitialValues({
            'selected_feed_mode': 'list:list-a',
          });
          sharedPreferences = await SharedPreferences.getInstance();
          when(
            () => mockCuratedListRepository.getListById(list.authorScopedId),
          ).thenReturn(list);
          when(
            () => mockCuratedListRepository.getOrderedVideoIds(
              'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa:list-a',
            ),
          ).thenReturn(['video-a', 'video-b']);
          when(
            () => mockVideosRepository.getVideosForList(['video-a', 'video-b']),
          ).thenAnswer((_) async => createTestVideos(3));
        },
        build: createBlocWithCache,
        act: (bloc) => bloc.add(const VideoFeedStarted()),
        expect: () => [
          isA<VideoFeedBlocState>().having(
            (s) => s.source.type,
            'source',
            VideoFeedSourceType.subscribedList,
          ),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'count', 3),
        ],
        verify: (_) {
          expect(
            sharedPreferences.getString('selected_feed_mode'),
            'curated:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa:list-a',
          );
          verifyNever(
            () => mockCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          );
        },
      );

      feedBlocTest(
        'filters cached videos through applyContentPreferences',
        setUp: () {
          final hidden = VideoEvent(
            id: '1' * 64,
            pubkey: '0' * 64,
            createdAt: 1704067200,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
            title: 'Hidden',
            videoUrl: 'https://example.com/hidden.mp4',
            moderationLabels: const ['nudity'],
          );
          final visible = VideoEvent(
            id: '2' * 64,
            pubkey: '0' * 64,
            createdAt: 1704067200,
            content: '',
            timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
            title: 'Visible',
            videoUrl: 'https://example.com/visible.mp4',
          );

          when(
            () => mockCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).thenAnswer((_) async => [hidden, visible]);
          when(
            () => mockVideosRepository.applyContentPreferences(any()),
          ).thenReturn([visible]);
          stubFollowingFetch([hidden, visible]);
        },
        build: createBlocWithCache,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.videos.length, 'filtered cached count', 1)
              .having((s) => s.videos.first.id, 'visible id', '2' * 64),
          isA<VideoFeedBlocState>().having(
            (s) => s.videos.length,
            'spliced count',
            2,
          ),
        ],
        verify: (_) {
          final captured = verify(
            () => mockVideosRepository.applyContentPreferences(captureAny()),
          ).captured;
          final list = captured.first as List<VideoEvent>;
          expect(list.map((v) => v.id), contains('1' * 64));
          expect(list.map((v) => v.id), contains('2' * 64));
        },
      );

      feedBlocTest(
        'advances the resume window past the active position on a fetch',
        setUp: () => stubFollowingFetch(createTestVideos(3, idPrefix: 'fresh')),
        build: createBlocWithCache,
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        verify: (_) {
          // Active index 0 + offset 1 = 1 → forward window starts past the
          // just-shown video, dropping only it.
          final captured = verify(
            () => mockCache.writeVideos(
              pubkey: any(named: 'pubkey'),
              mode: 'following',
              videos: captureAny(named: 'videos'),
            ),
          ).captured;
          final window = captured.last as List<VideoEvent>;
          expect(window.map((v) => v.id), equals(['fresh-1', 'fresh-2']));
        },
      );

      feedBlocTest(
        'on swipe, persists the forward window starting past the active video',
        setUp: () => stubFollowingFetch(createTestVideos(5, idPrefix: 'fresh')),
        build: createBlocWithCache,
        act: (bloc) async {
          final loaded = bloc.stream.firstWhere(
            (state) => state.status == VideoFeedStatus.success,
          );
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await loaded;
          expect(bloc.state.videos, hasLength(5));
          expect(bloc.state.currentIndex, 0);

          final persisted = Completer<void>();
          when(
            () => mockCache.writeVideos(
              pubkey: any(named: 'pubkey'),
              mode: 'following',
              videos: any(named: 'videos', that: hasLength(2)),
            ),
          ).thenAnswer((_) async {
            if (!persisted.isCompleted) persisted.complete();
          });
          bloc.add(const VideoFeedActiveIndexChanged(2));
          await persisted.future;
        },
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos.length, 'count', 5),
          isA<VideoFeedBlocState>().having(
            (s) => s.currentIndex,
            'active index',
            2,
          ),
        ],
        verify: (_) {
          // Last write is the swipe: active index 2 + offset 1 = 3 →
          // [fresh-3, fresh-4]. (An earlier load-time write from index 0 also
          // occurs.)
          final captured = verify(
            () => mockCache.writeVideos(
              pubkey: any(named: 'pubkey'),
              mode: 'following',
              videos: captureAny(named: 'videos'),
            ),
          ).captured;
          final window = captured.last as List<VideoEvent>;
          expect(window.map((v) => v.id), equals(['fresh-3', 'fresh-4']));
        },
      );

      feedBlocTest(
        'clears the resume cache when swiped to the end of the window',
        setUp: () => stubFollowingFetch(createTestVideos(3, idPrefix: 'fresh')),
        build: createBlocWithCache,
        act: (bloc) async {
          final loaded = bloc.stream.firstWhere(
            (state) => state.status == VideoFeedStatus.success,
          );
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await loaded;
          expect(bloc.state.videos, hasLength(3));
          expect(bloc.state.currentIndex, 0);

          final cleared = Completer<void>();
          when(
            () => mockCache.clearVideos(
              pubkey: any(named: 'pubkey'),
              mode: 'following',
            ),
          ).thenAnswer((_) async {
            if (!cleared.isCompleted) cleared.complete();
          });
          // Index 2 + offset 1 = 3 == length → nothing left to resume to.
          bloc.add(const VideoFeedActiveIndexChanged(2));
          await cleared.future;
        },
        verify: (_) {
          // An empty forward window must invalidate the key, not no-op — else
          // the next cold start re-serves already-seen videos.
          verify(
            () => mockCache.clearVideos(
              pubkey: any(named: 'pubkey'),
              mode: 'following',
            ),
          ).called(1);
          // No write should ever carry an empty list (those route to clear).
          final writes = verify(
            () => mockCache.writeVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
              videos: captureAny(named: 'videos'),
            ),
          ).captured;
          expect(
            writes.every((w) => (w as List<VideoEvent>).isNotEmpty),
            isTrue,
          );
        },
      );
    });

    group('creator profile prefetching', () {
      final pubkeyA = 'a' * 64;
      final pubkeyB = 'b' * 64;
      final pubkeyC = 'c' * 64;

      VideoEvent videoWithPubkey(String id, String pubkey, {int? createdAt}) {
        final timestamp =
            createdAt ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
        return VideoEvent(
          id: id,
          pubkey: pubkey,
          createdAt: timestamp,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp * 1000),
          title: 'Test Video $id',
          videoUrl: 'https://example.com/$id.mp4',
          thumbnailUrl: 'https://example.com/$id.jpg',
        );
      }

      UserProfile profileForPubkey(String pubkey) => UserProfile(
        pubkey: pubkey,
        eventId: 'event-$pubkey',
        rawData: const {},
        createdAt: DateTime(2024),
      );

      feedBlocTest(
        'fetches creator profiles when videos load',
        setUp: () {
          final baseTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final videos = [
            videoWithPubkey('v1', pubkeyA, createdAt: baseTime),
            videoWithPubkey('v2', pubkeyB, createdAt: baseTime - 1),
          ];

          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: videos));

          when(
            () => mockProfileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer(
            (_) async => {
              pubkeyA: profileForPubkey(pubkeyA),
              pubkeyB: profileForPubkey(pubkeyB),
            },
          );
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          profileRepository: mockProfileRepository,
        ),
        act: (bloc) =>
            bloc.add(const VideoFeedStarted(mode: FeedMode.following)),
        verify: (_) {
          verify(
            () => mockProfileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).called(1);
        },
        expect: () => [
          const VideoFeedBlocState(mode: FeedMode.following),
          // Videos loaded (no profiles yet)
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos, 'videos', hasLength(2))
              .having((s) => s.creatorProfiles, 'profiles', isEmpty),
          // Profiles fetched
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.creatorProfiles, 'profiles', hasLength(2)),
        ],
      );

      feedBlocTest(
        'fetches only new profiles on pagination',
        setUp: () {
          final baseTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final initialVideos = [
            videoWithPubkey('v1', pubkeyA, createdAt: baseTime),
          ];
          final moreVideos = [
            videoWithPubkey('v2', pubkeyB, createdAt: baseTime - 2),
            videoWithPubkey('v3', pubkeyC, createdAt: baseTime - 3),
          ];

          var callCount = 0;
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async {
            callCount++;
            if (callCount == 1) {
              return HomeFeedResult(
                videos: initialVideos,
                paginationCursor: 'page-2',
                hasMore: true,
              );
            }
            return HomeFeedResult(videos: moreVideos);
          });

          when(
            () => mockProfileRepository.fetchBatchProfiles(pubkeys: [pubkeyA]),
          ).thenAnswer((_) async => {pubkeyA: profileForPubkey(pubkeyA)});

          when(
            () => mockProfileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys', that: isNot(equals([pubkeyA]))),
            ),
          ).thenAnswer(
            (_) async => {
              pubkeyB: profileForPubkey(pubkeyB),
              pubkeyC: profileForPubkey(pubkeyC),
            },
          );
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          profileRepository: mockProfileRepository,
        ),
        act: (bloc) async {
          final loaded = bloc.stream.firstWhere(
            (state) => state.creatorProfiles.containsKey(pubkeyA),
          );
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await loaded;
          bloc.add(const VideoFeedLoadMoreRequested());
        },
        verify: (_) {
          verify(
            () => mockProfileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).called(2);
        },
        expect: () => [
          // Loading
          const VideoFeedBlocState(mode: FeedMode.following),
          // Initial videos loaded
          isA<VideoFeedBlocState>()
              .having((s) => s.status, 'status', VideoFeedStatus.success)
              .having((s) => s.videos, 'videos', hasLength(1)),
          // Profiles for initial videos
          isA<VideoFeedBlocState>().having(
            (s) => s.creatorProfiles,
            'profiles after initial',
            hasLength(1),
          ),
          // Pagination loading
          isA<VideoFeedBlocState>().having(
            (s) => s.isLoadingMore,
            'isLoadingMore',
            isTrue,
          ),
          // Pagination complete
          isA<VideoFeedBlocState>()
              .having((s) => s.videos, 'videos', hasLength(3))
              .having((s) => s.isLoadingMore, 'isLoadingMore', isFalse),
          // Profiles for new creators
          isA<VideoFeedBlocState>().having(
            (s) => s.creatorProfiles,
            'profiles after pagination',
            hasLength(3),
          ),
        ],
      );

      test(
        'paginates while profiles load and skips in-flight creators',
        () async {
          final pendingProfiles = Completer<Map<String, UserProfile>>();
          final requestedBatches = <List<String>>[];
          when(
            () => mockProfileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).thenAnswer((invocation) async {
            final pubkeys = invocation.namedArguments[#pubkeys] as List<String>;
            requestedBatches.add(pubkeys);
            if (pubkeys.contains(pubkeyB)) return pendingProfiles.future;
            return {
              for (final pubkey in pubkeys) pubkey: profileForPubkey(pubkey),
            };
          });

          final pages = [
            HomeFeedResult(
              videos: [videoWithPubkey('v1', pubkeyA)],
              paginationCursor: 'page-2',
              hasMore: true,
            ),
            HomeFeedResult(
              videos: [videoWithPubkey('v2', pubkeyB)],
              paginationCursor: 'page-3',
              hasMore: true,
            ),
            HomeFeedResult(
              videos: [
                videoWithPubkey('v3', pubkeyB),
                videoWithPubkey('v4', pubkeyC),
              ],
            ),
          ].iterator;
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async {
            expect(pages.moveNext(), isTrue);
            return pages.current;
          });

          final bloc = VideoFeedBloc(
            videosRepository: mockVideosRepository,
            followRepository: mockFollowRepository,
            curatedListRepository: mockCuratedListRepository,
            profileRepository: mockProfileRepository,
          );
          addTearDown(bloc.close);
          addTearDown(() {
            if (!pendingProfiles.isCompleted) pendingProfiles.complete({});
          });

          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(bloc.state.paginationCursor, 'page-3');
          expect(requestedBatches, [
            [pubkeyA],
            [pubkeyB],
          ]);

          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(bloc.state.videos.map((video) => video.id), [
            'v1',
            'v2',
            'v3',
            'v4',
          ]);
          expect(requestedBatches, [
            [pubkeyA],
            [pubkeyB],
            [pubkeyC],
          ]);
          expect(
            bloc.state.creatorProfiles.keys,
            unorderedEquals([pubkeyA, pubkeyC]),
          );

          pendingProfiles.complete({pubkeyB: profileForPubkey(pubkeyB)});
          await pumpEventQueue();
          expect(
            bloc.state.creatorProfiles.keys,
            unorderedEquals([pubkeyA, pubkeyB, pubkeyC]),
          );
        },
      );

      feedBlocTest(
        'does not re-fetch existing profiles on pagination',
        setUp: () {
          final baseTime = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final initialVideos = [
            videoWithPubkey('v1', pubkeyA, createdAt: baseTime),
          ];
          // Pagination returns a video from the same creator
          final moreVideos = [
            videoWithPubkey('v2', pubkeyA, createdAt: baseTime - 2),
          ];

          var callCount = 0;
          when(
            () => mockVideosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async {
            callCount++;
            if (callCount == 1) {
              return HomeFeedResult(videos: initialVideos);
            }
            return HomeFeedResult(videos: moreVideos);
          });

          when(
            () => mockProfileRepository.fetchBatchProfiles(pubkeys: [pubkeyA]),
          ).thenAnswer((_) async => {pubkeyA: profileForPubkey(pubkeyA)});
        },
        build: () => VideoFeedBloc(
          videosRepository: mockVideosRepository,
          followRepository: mockFollowRepository,
          curatedListRepository: mockCuratedListRepository,
          profileRepository: mockProfileRepository,
        ),
        act: (bloc) async {
          final loaded = bloc.stream.firstWhere(
            (state) => state.creatorProfiles.containsKey(pubkeyA),
          );
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await loaded;
          bloc.add(const VideoFeedLoadMoreRequested());
        },
        verify: (_) {
          // fetchBatchProfiles should only be called once (initial load).
          // Pagination has no new pubkeys, so no second call.
          verify(
            () => mockProfileRepository.fetchBatchProfiles(
              pubkeys: any(named: 'pubkeys'),
            ),
          ).called(1);
        },
      );
    });
  });
}
