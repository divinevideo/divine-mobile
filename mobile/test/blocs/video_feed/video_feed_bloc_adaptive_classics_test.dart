// ABOUTME: Pins how Home's VideoFeedBloc follows the Adaptive Classics gate:
// ABOUTME: an archive slice stays archive, and a session slice is not cached.

import 'dart:async';

import 'package:cache_sync/cache_sync.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_feed/home_feed_cache.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockVideosRepository extends Mock implements VideosRepository {
  @override
  Future<List<VideoEvent>> applyHomeFeedPreferences(
    List<VideoEvent> videos,
  ) async => applyContentPreferences(videos);

  @override
  bool isVideoKnownDeleted(VideoEvent video) => false;

  @override
  bool isBlocked(VideoEvent video) => false;
}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockHomeFeedCache extends Mock implements HomeFeedCache {}

/// Keeps the cold-start serve path off the shared on-disk cache.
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

VideoEvent _video(int n) {
  final timestamp = 1700000000 - n;
  return VideoEvent(
    id: n.toRadixString(16).padLeft(64, '0'),
    pubkey: testPubkeyFromSeed(n),
    createdAt: timestamp,
    content: '',
    timestamp: DateTime.fromMillisecondsSinceEpoch(timestamp * 1000),
    title: 'Classic $n',
    videoUrl: 'https://example.com/$n.mp4',
    thumbnailUrl: 'https://example.com/$n.jpg',
  );
}

void main() {
  setUpAll(() => registerFallbackValue(<VideoEvent>[]));

  group('$VideoFeedBloc adaptive Classics gate', () {
    late _MockVideosRepository videosRepository;
    late _MockFollowRepository followRepository;
    late _MockCuratedListRepository curatedListRepository;
    late StreamController<bool> gate;
    late Completer<HomeFeedResult> firstArchivePage;
    final archiveCursors = <String?>[];
    var sessionReads = 0;

    setUp(() async {
      await CacheSync.init(dao: _FakeCacheDao());
      videosRepository = _MockVideosRepository();
      followRepository = _MockFollowRepository();
      curatedListRepository = _MockCuratedListRepository();
      gate = StreamController<bool>();
      firstArchivePage = Completer<HomeFeedResult>();
      archiveCursors.clear();
      sessionReads = 0;
      when(
        () => followRepository.followingStream,
      ).thenAnswer((_) => const Stream.empty());
      when(() => followRepository.followingPubkeys).thenReturn([]);
      when(
        () => curatedListRepository.subscribedListsStream,
      ).thenAnswer((_) => const Stream.empty());
      when(() => curatedListRepository.subscriptionSnapshot).thenReturn(
        CuratedListSubscriptionSnapshot(lists: const [], isComplete: true),
      );
      when(
        () => curatedListRepository.subscriptionSnapshots,
      ).thenAnswer((_) => const Stream.empty());
      when(() => curatedListRepository.getSubscribedLists()).thenReturn([]);
      when(
        () => curatedListRepository.hasCompleteSubscriptionSnapshot,
      ).thenReturn(true);
      when(
        () => videosRepository.applyContentPreferences(
          any(),
          includeUnavailable: any(named: 'includeUnavailable'),
          onHidden: any(named: 'onHidden'),
        ),
      ).thenAnswer((i) => i.positionalArguments.single as List<VideoEvent>);
      when(
        () => videosRepository.getClassicVideos(
          cursor: any(named: 'cursor'),
          skipCache: any(named: 'skipCache'),
          archiveOnly: true,
        ),
      ).thenAnswer((call) {
        final cursor = call.namedArguments[#cursor] as String?;
        archiveCursors.add(cursor);
        if (cursor == null) return firstArchivePage.future;
        return Future.value(HomeFeedResult(videos: [_video(4)]));
      });
    });

    tearDown(() => gate.close());

    VideoFeedBloc buildBloc() => VideoFeedBloc(
      videosRepository: videosRepository,
      followRepository: followRepository,
      curatedListRepository: curatedListRepository,
      createClassicSession: () => ClassicFeedSession(
        loadPage: (_) async {
          sessionReads++;
          return HomeFeedResult(videos: [_video(20)], hasMore: true);
        },
      ),
      adaptiveClassicsEnabledStream: gate.stream,
    );

    Future<VideoFeedBloc> startOnClassics() async {
      final bloc = buildBloc();
      addTearDown(bloc.close);
      // The seeded value at cold start, before Keycast has answered.
      gate.add(false);
      bloc.add(const VideoFeedStarted(mode: FeedMode.classic, forceMode: true));
      await pumpEventQueue();
      expect(archiveCursors, [null], reason: 'first archive page in flight');
      return bloc;
    }

    void completeFirstArchivePage() => firstArchivePage.complete(
      HomeFeedResult(
        videos: [_video(1), _video(2), _video(3)],
        paginationCursor: 'archive-2',
        hasMore: true,
      ),
    );

    group('$VideoFeedStarted', () {
      test(
        'keeps paging the archive when the gate opens during the first load',
        () async {
          final bloc = await startOnClassics();

          gate.add(true);
          await pumpEventQueue();
          completeFirstArchivePage();
          await pumpEventQueue();

          expect(bloc.state.status, VideoFeedStatus.success);
          expect(bloc.state.videos.map((v) => v.title), [
            'Classic 1',
            'Classic 2',
            'Classic 3',
          ]);

          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();

          expect(archiveCursors, [null, 'archive-2']);
          expect(sessionReads, isZero);
          expect(bloc.state.videos.last.title, 'Classic 4');
        },
      );
    });

    group('$VideoFeedSourceChanged', () {
      test(
        're-selecting Classics keeps the archive slice and its pagination',
        () async {
          final bloc = await startOnClassics();
          completeFirstArchivePage();
          await pumpEventQueue();
          gate.add(true);
          await pumpEventQueue();

          bloc.add(const VideoFeedSourceChanged(VideoFeedSource.classic()));
          await pumpEventQueue();

          expect(bloc.state.videos, hasLength(3));
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();

          expect(archiveCursors, [null, 'archive-2']);
          expect(sessionReads, isZero);
          expect(bloc.state.videos, hasLength(4));
        },
      );
    });

    group('$VideoFeedBlocklistChanged', () {
      test('drops the clips of an account the viewer blocks', () async {
        final blocked = _video(21);
        final bloc = VideoFeedBloc(
          videosRepository: videosRepository,
          followRepository: followRepository,
          curatedListRepository: curatedListRepository,
          classicSession: ClassicFeedSession(
            loadPage: (_) async => HomeFeedResult(
              videos: [_video(20), blocked, _video(22)],
              hasMore: false,
            ),
          ),
          adaptiveClassicsEnabledStream: gate.stream,
        );
        addTearDown(bloc.close);
        gate.add(true);
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await pumpEventQueue();
        expect(bloc.state.videos, [_video(20), blocked, _video(22)]);

        when(
          () => videosRepository.applyContentPreferences(
            any(),
            includeUnavailable: true,
            onHidden: any(named: 'onHidden'),
          ),
        ).thenAnswer(
          (call) => (call.positionalArguments.single as List<VideoEvent>)
              .where((video) => video.pubkey != blocked.pubkey)
              .toList(),
        );
        bloc.add(VideoFeedBlocklistChanged(blockedPubkey: blocked.pubkey));
        await pumpEventQueue();

        expect(bloc.state.videos, [_video(20), _video(22)]);
      });

      test('says that a block emptied the feed', () async {
        final blocked = _video(21);
        final bloc = VideoFeedBloc(
          videosRepository: videosRepository,
          followRepository: followRepository,
          curatedListRepository: curatedListRepository,
          classicSession: ClassicFeedSession(
            loadPage: (_) async =>
                HomeFeedResult(videos: [blocked], hasMore: false),
            // Home's session filters its own queue the same way.
            filter: (videos) => videosRepository.applyContentPreferences(
              videos,
              includeUnavailable: true,
            ),
          ),
          adaptiveClassicsEnabledStream: gate.stream,
        );
        addTearDown(bloc.close);
        gate.add(true);
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await pumpEventQueue();
        expect(bloc.state.videos, [blocked]);

        when(
          () => videosRepository.applyContentPreferences(
            any(),
            includeUnavailable: true,
            onHidden: any(named: 'onHidden'),
          ),
        ).thenAnswer((call) {
          final onHidden =
              call.namedArguments[#onHidden]
                  as void Function(FeedHiddenReason)?;
          for (final _ in call.positionalArguments.single as List<VideoEvent>) {
            onHidden?.call(FeedHiddenReason.blocked);
          }
          return [];
        });
        bloc.add(VideoFeedBlocklistChanged(blockedPubkey: blocked.pubkey));
        await pumpEventQueue();

        expect(bloc.state.videos, isEmpty);
        expect(bloc.state.hiddenReasons, {FeedHiddenReason.blocked});
      });
    });

    test(
      'keeps the archive cursor when the gate closes without a session',
      () async {
        final bloc = await startOnClassics();
        completeFirstArchivePage();
        await pumpEventQueue();

        gate.add(true);
        await pumpEventQueue();
        gate.add(false);
        await pumpEventQueue();

        expect(bloc.state.paginationCursor, 'archive-2');
        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(archiveCursors, [null, 'archive-2']);
      },
    );

    test(
      'continues on the archive after an exhausted adaptive session closes',
      () async {
        final bloc = VideoFeedBloc(
          videosRepository: videosRepository,
          followRepository: followRepository,
          curatedListRepository: curatedListRepository,
          classicSession: ClassicFeedSession(
            loadPage: (_) async =>
                HomeFeedResult(videos: [_video(20)], hasMore: false),
          ),
          adaptiveClassicsEnabledStream: gate.stream,
        );
        addTearDown(bloc.close);
        gate.add(true);
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await pumpEventQueue();
        expect(bloc.state.hasMore, isFalse);
        expect(bloc.state.videos, [_video(20)]);

        completeFirstArchivePage();
        gate.add(false);
        await pumpEventQueue();

        expect(archiveCursors, [null]);
        expect(bloc.state.videos, [
          _video(20),
          _video(1),
          _video(2),
          _video(3),
        ]);
      },
    );

    test(
      'drops unplayed ranked clips and continues on the archive when the gate '
      'closes',
      () async {
        final bloc = VideoFeedBloc(
          videosRepository: videosRepository,
          followRepository: followRepository,
          curatedListRepository: curatedListRepository,
          classicSession: ClassicFeedSession(
            loadPage: (_) async => HomeFeedResult(
              videos: [_video(20), _video(21), _video(22)],
              paginationCursor: 'recommendation-2',
              hasMore: true,
              recommendationPageCount: 1,
            ),
          ),
          adaptiveClassicsEnabledStream: gate.stream,
        );
        addTearDown(bloc.close);
        gate.add(true);
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await pumpEventQueue();
        bloc.add(const VideoFeedActiveIndexChanged(1));
        await pumpEventQueue();
        expect(bloc.state.currentIndex, 1);

        completeFirstArchivePage();
        gate.add(false);
        await pumpEventQueue();

        expect(archiveCursors, [null]);
        expect(bloc.state.videos, [
          _video(20),
          _video(21),
          _video(1),
          _video(2),
          _video(3),
        ]);
        expect(bloc.state.currentIndex, 1);
        expect(bloc.state.paginationCursor, 'archive-2');
      },
    );

    test(
      'continues on the archive without waiting for stale adaptive pagination',
      () async {
        final stalePage = Completer<HomeFeedResult>();
        final recommendationCursors = <String?>[];
        final bloc = VideoFeedBloc(
          videosRepository: videosRepository,
          followRepository: followRepository,
          curatedListRepository: curatedListRepository,
          classicSession: ClassicFeedSession(
            loadPage: (request) async {
              recommendationCursors.add(request.cursor);
              if (request.cursor != null) return stalePage.future;
              return HomeFeedResult(
                videos: [_video(20), _video(21)],
                paginationCursor: 'recommendation-2',
                hasMore: true,
                recommendationPageCount: 1,
              );
            },
          ),
          adaptiveClassicsEnabledStream: gate.stream,
        );
        addTearDown(() async {
          if (!stalePage.isCompleted) {
            stalePage.complete(const HomeFeedResult(videos: []));
          }
          await bloc.close();
        });
        gate.add(true);
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await pumpEventQueue();
        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(recommendationCursors, [null, 'recommendation-2']);
        expect(bloc.state.isLoadingMore, isTrue);

        completeFirstArchivePage();
        gate.add(false);
        await pumpEventQueue();

        expect(archiveCursors, [null]);
        expect(bloc.state.videos, [
          _video(20),
          _video(1),
          _video(2),
          _video(3),
        ]);
        expect(bloc.state.currentIndex, 0);

        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(archiveCursors, [null, 'archive-2']);
        expect(bloc.state.videos.last, _video(4));

        final archiveState = bloc.state;
        stalePage.complete(
          HomeFeedResult(videos: [_video(22)], recommendationPageCount: 1),
        );
        await pumpEventQueue();
        expect(bloc.state, archiveState);
      },
    );

    test(
      'starts archive pagination before the gate-close event is delivered',
      () async {
        var allowed = true;
        final recommendationCursors = <String?>[];
        final bloc = VideoFeedBloc(
          videosRepository: videosRepository,
          followRepository: followRepository,
          curatedListRepository: curatedListRepository,
          classicSession: ClassicFeedSession(
            loadPage: (request) async {
              recommendationCursors.add(request.cursor);
              return HomeFeedResult(
                videos: [_video(20)],
                paginationCursor: 'recommendation-2',
                hasMore: true,
                recommendationPageCount: 1,
              );
            },
          ),
          adaptiveClassicsEnabledStream: gate.stream,
          isAdaptiveClassicsAllowed: () => allowed,
        );
        addTearDown(bloc.close);
        gate.add(true);
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await pumpEventQueue();
        expect(bloc.state.paginationCursor, 'recommendation-2');

        completeFirstArchivePage();
        allowed = false;
        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        gate.add(false);
        await pumpEventQueue();

        expect(recommendationCursors, [null]);
        expect(archiveCursors, [null]);
        expect(bloc.state.paginationCursor, 'archive-2');
      },
    );

    group('restart cache', () {
      late _MockHomeFeedCache homeFeedCache;

      setUp(() {
        homeFeedCache = _MockHomeFeedCache();
        when(
          () => homeFeedCache.readVideos(
            pubkey: any(named: 'pubkey'),
            mode: any(named: 'mode'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => homeFeedCache.writeVideos(
            pubkey: any(named: 'pubkey'),
            mode: any(named: 'mode'),
            videos: any(named: 'videos'),
          ),
        ).thenAnswer((_) async {});
        when(
          () => homeFeedCache.clearVideos(
            pubkey: any(named: 'pubkey'),
            mode: any(named: 'mode'),
          ),
        ).thenAnswer((_) async {});
      });

      VideoFeedBloc buildCachingBloc({ClassicFeedSession? classicSession}) =>
          VideoFeedBloc(
            videosRepository: videosRepository,
            followRepository: followRepository,
            curatedListRepository: curatedListRepository,
            homeFeedCache: homeFeedCache,
            classicSession: classicSession,
            adaptiveClassicsEnabledStream: gate.stream,
          );

      List<VideoEvent> classicWrites() => verify(
        () => homeFeedCache.writeVideos(
          pubkey: any(named: 'pubkey'),
          mode: FeedMode.classic.name,
          videos: captureAny(named: 'videos'),
        ),
      ).captured.expand((videos) => videos as List<VideoEvent>).toList();

      test('persists an archive slice as the resume window', () async {
        final bloc = buildCachingBloc();
        gate.add(false);
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await pumpEventQueue();
        firstArchivePage.complete(
          HomeFeedResult(
            videos: [for (var n = 1; n <= 6; n++) _video(n)],
            paginationCursor: 'archive-2',
            hasMore: true,
          ),
        );
        await pumpEventQueue();

        bloc.add(const VideoFeedActiveIndexChanged(1));
        await pumpEventQueue();
        await bloc.close();

        expect(classicWrites(), isNotEmpty);
      });

      test(
        'does not persist the personalized slice left after the gate closes',
        () async {
          final session = ClassicFeedSession(
            loadPage: (_) async => HomeFeedResult(
              videos: [for (var n = 20; n < 26; n++) _video(n)],
              hasMore: true,
              recommendationPageCount: 1,
            ),
          );
          final bloc = buildCachingBloc(classicSession: session);
          gate.add(true);
          bloc.add(
            const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
          );
          await pumpEventQueue();
          expect(bloc.state.videos.first.title, 'Classic 20');

          gate.add(false);
          await pumpEventQueue();
          bloc.add(const VideoFeedActiveIndexChanged(1));
          await pumpEventQueue();
          await bloc.close();

          verifyNever(
            () => homeFeedCache.writeVideos(
              pubkey: any(named: 'pubkey'),
              mode: FeedMode.classic.name,
              videos: any(named: 'videos'),
            ),
          );
        },
      );
    });
  });
}
