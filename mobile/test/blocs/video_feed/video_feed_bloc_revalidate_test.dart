// ABOUTME: Tests that a cold start revalidates instead of trusting the cache
// ABOUTME: Pins the #7719 fix: serve cached content, then fetch fresh

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:feed_tuning_repository/feed_tuning_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_feed/home_feed_cache.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:openvine/repositories/onboarding_tutorial_feed.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/feed_bloc_test_helper.dart';

class _MockVideosRepository extends Mock implements VideosRepository {
  // These bloc tests supply content policy through the existing stub and
  // have no seen-history service. Cache reads use that same supplied policy.
  @override
  Future<List<VideoEvent>> applyHomeFeedPreferences(
    List<VideoEvent> videos,
  ) async => applyContentPreferences(videos);

  @override
  bool isVideoKnownDeleted(VideoEvent video) => false;
}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockFeedTuningRepository extends Mock implements FeedTuningRepository {}

class _MockHomeFeedCache extends Mock implements HomeFeedCache {}

String _id(int value) => value.toRadixString(16).padLeft(64, '0');

VideoEvent _video(String id) => VideoEvent(
  id: id,
  pubkey: '0000000000000000000000000000000000000000000000000000000000000000',
  createdAt: 1755300000,
  content: 'c',
  timestamp: DateTime.utc(2026, 8, 16),
  videoUrl: 'https://example.com/$id.mp4',
);

void main() {
  group(VideoFeedBloc, () {
    group('VideoFeedStarted', () {
      late _MockVideosRepository videosRepository;
      late _MockFollowRepository followRepository;
      late _MockCuratedListRepository curatedListRepository;
      late _MockFeedTuningRepository feedTuningRepository;
      late _MockHomeFeedCache homeFeedCache;
      late Completer<HomeFeedResult> freshResult;

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        videosRepository = _MockVideosRepository();
        followRepository = _MockFollowRepository();
        curatedListRepository = _MockCuratedListRepository();
        feedTuningRepository = _MockFeedTuningRepository();
        homeFeedCache = _MockHomeFeedCache();
        freshResult = Completer<HomeFeedResult>();

        when(() => followRepository.followingPubkeys).thenReturn([]);
        when(
          () => followRepository.followingStream,
        ).thenAnswer((_) => BehaviorSubject<List<String>>.seeded([]));
        when(() => curatedListRepository.getSubscribedLists()).thenReturn([]);
        when(
          () => curatedListRepository.subscriptionSnapshots,
        ).thenAnswer((_) => const Stream.empty());
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((_) async => HomeFeedResult(videos: [_video('fresh')]));
        when(
          () => videosRepository.applyContentPreferences(
            any(),
            includeUnavailable: any(named: 'includeUnavailable'),
          ),
        ).thenAnswer(
          (invocation) =>
              invocation.positionalArguments.single as List<VideoEvent>,
        );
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
        when(
          () => videosRepository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            archiveOnly: true,
          ),
        ).thenAnswer((_) async => HomeFeedResult(videos: [_video('c')]));
        when(
          () => videosRepository.getRecommendedVideos(
            userPubkey: any(named: 'userPubkey'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
            revalidate: any(named: 'revalidate'),
          ),
        ).thenAnswer((_) async => HomeFeedResult(videos: [_video('rec')]));
      });

      VideoFeedBloc buildBloc({
        Duration autoRefreshMinInterval = Duration.zero,
        ClassicFeedPageDecorator? decorateClassicPage,
        bool Function(VideoEvent)? isStarterClassic,
        ClassicFeedSession? classicSession,
        Stream<void>? warmupProgress,
        SharedPreferences? preferences,
        String? viewer,
        int openingPercent = 0,
        bool allowed = true,
        void Function(bool)? recordOpening,
      }) => VideoFeedBloc(
        videosRepository: videosRepository,
        followRepository: followRepository,
        curatedListRepository: curatedListRepository,
        feedTuningRepository: feedTuningRepository,
        homeFeedCache: homeFeedCache,
        autoRefreshMinInterval: autoRefreshMinInterval,
        decorateClassicPage: decorateClassicPage,
        isStarterClassic: isStarterClassic,
        classicSession: classicSession,
        classicsWarmupProgress: warmupProgress,
        openingPercent: openingPercent,
        allowOpening: () => allowed,
        recordOpening: recordOpening,
        sharedPreferences: preferences,
        userPubkey: viewer,
      );

      for (final allowed in [false, true]) {
        test('automatic opening respects eligibility ($allowed)', () async {
          final viewer = _id(10);
          final preferences = await SharedPreferences.getInstance();
          await ClassicsWarmup.enroll(preferences, viewer);
          final assignments = <bool>[];
          final bloc = buildBloc(
            viewer: viewer,
            preferences: preferences,
            allowed: allowed,
            openingPercent: 5,
            recordOpening: assignments.add,
          );
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted());
          await pumpEventQueue();
          expect(
            bloc.state.source.mode,
            allowed ? FeedMode.forYou : FeedMode.classic,
          );
          expect(assignments, allowed ? [true] : isEmpty);
          expect(ClassicsWarmup.startsInClassics(preferences, viewer), isTrue);
        });
      }

      test('a saved Classics choice always wins', () async {
        final viewer = _id(10);
        final preferences = await SharedPreferences.getInstance();
        await ClassicsWarmup.enroll(preferences, viewer);
        await preferences.setString(
          '${legacyHomeFeedModeKey}_$viewer',
          FeedMode.classic.name,
        );
        final assignments = <bool>[];
        final bloc = buildBloc(
          viewer: viewer,
          preferences: preferences,
          openingPercent: 5,
          recordOpening: assignments.add,
        );
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted());
        await pumpEventQueue();
        expect(bloc.state.source.mode, FeedMode.classic);
        expect(assignments, isEmpty);
      });

      test('forced Classics never joins the opening experiment', () async {
        final viewer = _id(10);
        final preferences = await SharedPreferences.getInstance();
        await ClassicsWarmup.enroll(preferences, viewer);
        final assignments = <bool>[];
        final bloc = buildBloc(
          viewer: viewer,
          preferences: preferences,
          openingPercent: 5,
          recordOpening: assignments.add,
        );
        addTearDown(bloc.close);
        bloc.add(
          const VideoFeedStarted(mode: FeedMode.classic, forceMode: true),
        );
        await pumpEventQueue();
        expect(bloc.state.source.mode, FeedMode.classic);
        expect(assignments, isEmpty);
      });

      test(
        'filters watched tutorial revisions from the archive resume window',
        () async {
          final viewer = _id(1000);
          final preferences = await SharedPreferences.getInstance();
          await ClassicsWarmup.enroll(preferences, viewer);
          final history = ClassicsWarmup(preferences, viewer);
          addTearDown(history.close);
          final watched = _video(_id(101)).copyWith(
            pubkey: onboardingTutorialAuthor,
            addressableDTag: 'watched',
          );
          await history.recordView(watched.feedDedupKey);
          final cachedRevision = watched.copyWith(id: _id(102));
          final unseen = _video(_id(103))
              .copyWith(pubkey: onboardingTutorialAuthor);
          final classic = _video(_id(1));
          when(
            () => homeFeedCache.readVideos(pubkey: viewer, mode: 'classic'),
          ).thenAnswer((_) async => [cachedRevision, unseen, classic]);
          when(
            () => videosRepository.getClassicVideos(archiveOnly: true),
          ).thenAnswer((_) => freshResult.future);

          final bloc = buildBloc(preferences: preferences, viewer: viewer);
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
          await pumpEventQueue();
          final restoredVideos = bloc.state.videos;
          freshResult.complete(const HomeFeedResult(videos: []));
          await pumpEventQueue();

          expect(restoredVideos, [unseen, classic]);
        },
      );

      test(
        'filters a watched starter revision on cold resume before list hydration',
        () async {
          final viewer = _id(1000);
          final preferences = await SharedPreferences.getInstance();
          await ClassicsWarmup.enroll(preferences, viewer);
          final history = ClassicsWarmup(preferences, viewer);
          addTearDown(history.close);

          final watchedStarter = _video(_id(501)).copyWith(
            addressableDTag: 'starter',
          );
          final watchedRevision = watchedStarter.copyWith(id: _id(504));
          final unseenStarter = _video(_id(502));
          final classic = _video(_id(1));
          await history.recordView(watchedStarter.feedDedupKey);
          final starterResult = Completer<List<VideoEvent>>();
          final starterMixer = StarterClassicsFeedMixer(
            isEnabled: () => true,
            loadStarterClassics: () => starterResult.future,
            isWatched: (video) =>
                video.feedDedupKey == watchedStarter.feedDedupKey,
          );

          when(
            () => homeFeedCache.readVideos(pubkey: viewer, mode: 'classic'),
          ).thenAnswer((_) async => [watchedRevision, unseenStarter, classic]);
          when(
            () => videosRepository.getClassicVideos(archiveOnly: true),
          ).thenAnswer((_) => freshResult.future);

          final bloc = buildBloc(
            preferences: preferences,
            viewer: viewer,
            decorateClassicPage: starterMixer.prepare,
            isStarterClassic: starterMixer.isStarterClassic,
          );
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
          await pumpEventQueue();
          final restoredVideos = bloc.state.videos;
          freshResult.complete(const HomeFeedResult(videos: []));
          starterResult.complete([watchedRevision, unseenStarter]);
          await pumpEventQueue();

          expect(restoredVideos, [unseenStarter, classic]);
        },
      );

      for (final adaptive in [false, true]) {
        final path = adaptive ? 'adaptive' : 'archive';
        test('drops queued $path tutorials when warmup completes', () async {
          final viewer = _id(1000);
          final preferences = await SharedPreferences.getInstance();
          await preferences.setStringList(
            ClassicsWarmup.storageKey(viewer),
            List.generate(99, (i) => _id(200 + i)),
          );
          final history = ClassicsWarmup(preferences, viewer);
          addTearDown(history.close);
          final classics = List.generate(6, (i) => _video(_id(i + 1)));
          final tutorial = _video(_id(101)).copyWith(
            pubkey: onboardingTutorialAuthor,
          );
          final page = HomeFeedResult(videos: classics, hasMore: false);
          final mixer = TutorialFeedMixer(
            isEnabled: () =>
                ClassicsWarmup.startsInClassics(preferences, viewer),
            isTutorial: (v) => v.pubkey == onboardingTutorialAuthor,
            loadTutorials: () async => [tutorial],
          );
          when(() => videosRepository.getClassicVideos(archiveOnly: true))
              .thenAnswer((_) async => page);
          final session = adaptive
              ? ClassicFeedSession(
                  loadPage: (_) async => page,
                  decoratePage: mixer.prepare,
                )
              : null;
          final bloc = buildBloc(
            decorateClassicPage: mixer.prepare,
            classicSession: session,
            warmupProgress: history.progress,
            preferences: preferences,
            viewer: viewer,
          );
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
          await pumpEventQueue();
          expect(bloc.state.videos, [
            ...classics.take(5),
            tutorial,
            classics.last,
          ]);

          await history.recordView(classics.first.feedDedupKey);
          await pumpEventQueue();

          expect(bloc.state.videos, classics);
          expect(bloc.state.videos[bloc.state.currentIndex], classics.first);
          if (session != null) expect(session.state.videos, classics);
        });

        test(
          'prunes queued $path starter classic watched elsewhere without dropping active video',
          () async {
            final viewer = _id(1000);
            final preferences = await SharedPreferences.getInstance();
            await ClassicsWarmup.enroll(preferences, viewer);
            final history = ClassicsWarmup(preferences, viewer);
            addTearDown(history.close);

            final starter1 = _video(_id(501));
            final starter2 = _video(_id(502));
            final classics = List.generate(3, (i) => _video(_id(i + 1)));
            final page = HomeFeedResult(videos: classics, hasMore: false);
            final starterMixer = StarterClassicsFeedMixer(
              isEnabled: () =>
                  ClassicsWarmup.startsInClassics(preferences, viewer),
              loadStarterClassics: () async => [starter1, starter2],
              isWatched: (video) =>
                  ClassicsWarmup.activeViews(
                    preferences,
                    viewer,
                  )?.contains(video.feedDedupKey) ??
                  true,
            );
            when(() => videosRepository.getClassicVideos(archiveOnly: true))
                .thenAnswer((_) async => page);
            final session = adaptive
                ? ClassicFeedSession(
                    loadPage: (_) async => page,
                    decoratePage: starterMixer.prepare,
                    isProtectedPrefix: starterMixer.isStarterClassic,
                  )
                : null;
            final bloc = buildBloc(
              decorateClassicPage: starterMixer.prepare,
              isStarterClassic: starterMixer.isStarterClassic,
              classicSession: session,
              warmupProgress: history.progress,
              preferences: preferences,
              viewer: viewer,
            );
            addTearDown(bloc.close);
            bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
            await pumpEventQueue();
            expect(bloc.state.videos, hasLength(5));

            final activeStarter = bloc.state.videos.first;
            final queuedStarter = bloc.state.videos[1];
            // Watching the active starter keeps it in place; watching the
            // upcoming starter elsewhere prunes it from the upcoming queue.
            await history.recordView(activeStarter.feedDedupKey);
            await history.recordView(queuedStarter.feedDedupKey);
            await pumpEventQueue();

            expect(bloc.state.videos, [activeStarter, ...classics]);
            if (session != null) {
              expect(session.state.videos, [activeStarter, ...classics]);
            }
          },
        );
      }

      test('mixes tutorials through archive Home pagination only', () async {
        final tutorial = _video('a' * 64);
        final nextTutorial = _video('b' * 64);
        final first = List.generate(5, (index) => _video(_id(index + 1)));
        final next = List.generate(5, (index) => _video(_id(index + 11)));
        when(
          () => videosRepository.getClassicVideos(
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            archiveOnly: true,
          ),
        ).thenAnswer(
          (call) async => HomeFeedResult(
            videos: call.namedArguments[#cursor] == null ? first : next,
            paginationCursor: call.namedArguments[#cursor] == null
                ? 'next'
                : null,
            hasMore: call.namedArguments[#cursor] == null,
          ),
        );
        final mixer = TutorialFeedMixer(
          isEnabled: () => true,
          isTutorial: (video) =>
              [tutorial.id, nextTutorial.id].contains(video.id),
          loadTutorials: () async => [tutorial, nextTutorial],
        );
        final bloc = buildBloc(decorateClassicPage: mixer.prepare);
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
        await pumpEventQueue();
        expect(bloc.state.videos, [...first, tutorial]);
        bloc.add(const VideoFeedLoadMoreRequested());
        await pumpEventQueue();
        expect(bloc.state.videos, [...first, tutorial, ...next, nextTutorial]);
        expect(bloc.state.hasMore, isFalse);
        bloc.add(const VideoFeedModeChanged(FeedMode.latest));
        await pumpEventQueue();
        expect(bloc.state.videos, [_video('fresh')]);
      });

      test('rechecks block policy after waiting for tutorials', () async {
        final entered = Completer<void>();
        final ready = Completer<void>();
        var blocked = false;
        when(
          () => videosRepository.applyContentPreferences(
            any(),
            includeUnavailable: any(named: 'includeUnavailable'),
          ),
        ).thenAnswer(
          (call) => blocked
              ? <VideoEvent>[]
              : call.positionalArguments.single as List<VideoEvent>,
        );
        final bloc = buildBloc(
          decorateClassicPage: (page, preceding) async {
            entered.complete();
            await ready.future;
            return (_) => page;
          },
        );
        addTearDown(bloc.close);
        bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
        await entered.future;
        blocked = true;
        bloc.add(VideoFeedBlocklistChanged(blockedPubkey: _id(0)));
        await pumpEventQueue();
        ready.complete();
        await pumpEventQueue();
        expect(bloc.state.videos, isEmpty);
      });

      test(
        'spaces tutorials after the retained archive cache prefix',
        () async {
          final cached = [_video(_id(1)), _video(_id(2))];
          final fresh = List.generate(5, (i) => _video(_id(i + 10)));
          final tutorial = _video('a' * 64);
          when(
            () => homeFeedCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).thenAnswer((_) async => cached);
          when(
            () => videosRepository.getClassicVideos(
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: fresh));
          final mixer = TutorialFeedMixer(
            isEnabled: () => true,
            isTutorial: (v) => v.id == tutorial.id,
            loadTutorials: () async => [tutorial],
          );
          final bloc = buildBloc(decorateClassicPage: mixer.prepare);
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
          await pumpEventQueue();
          expect(bloc.state.videos, [
            ...cached,
            ...fresh.take(3),
            tutorial,
            ...fresh.skip(3),
          ]);
        },
      );

      test(
        'keeps playback and spacing when navigating during tutorial loading',
        () async {
          final cached = List.generate(4, (i) => _video(_id(i + 1)));
          final fresh = List.generate(5, (i) => _video(_id(i + 10)));
          final tutorial = _video('a' * 64);
          final entered = Completer<void>();
          final ready = Completer<List<VideoEvent>>();
          var tutorialReads = 0;
          when(
            () => homeFeedCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).thenAnswer((_) async => cached);
          when(
            () => videosRepository.getClassicVideos(
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).thenAnswer((_) async => HomeFeedResult(videos: fresh));
          final mixer = TutorialFeedMixer(
            isEnabled: () => true,
            isTutorial: (v) => v.id == tutorial.id,
            loadTutorials: () {
              tutorialReads++;
              if (!entered.isCompleted) entered.complete();
              return ready.future;
            },
          );
          final bloc = buildBloc(decorateClassicPage: mixer.prepare);
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
          await entered.future;
          bloc.add(const VideoFeedActiveIndexChanged(2));
          await pumpEventQueue();
          ready.complete([tutorial]);
          await pumpEventQueue();
          expect(bloc.state.videos, [
            ...cached,
            fresh.first,
            tutorial,
            ...fresh.skip(1),
          ]);
          expect(bloc.state.videos[bloc.state.currentIndex], cached[2]);
          expect(tutorialReads, 1);
        },
      );

      test(
        'spaces tutorials on cursorless append after a failed cache refresh',
        () async {
          final cached = [_video(_id(1)), _video(_id(2))];
          final fresh = List.generate(5, (i) => _video(_id(i + 10)));
          final tutorial = _video('a' * 64);
          var reads = 0;
          when(
            () => homeFeedCache.readVideos(
              pubkey: any(named: 'pubkey'),
              mode: any(named: 'mode'),
            ),
          ).thenAnswer((_) async => cached);
          when(
            () => videosRepository.getClassicVideos(
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).thenAnswer((_) async {
            if (++reads == 1) throw StateError('fresh page unavailable');
            return HomeFeedResult(videos: fresh, hasMore: false);
          });
          final mixer = TutorialFeedMixer(
            isEnabled: () => true,
            isTutorial: (v) => v.id == tutorial.id,
            loadTutorials: () async => [tutorial],
          );
          final bloc = buildBloc(decorateClassicPage: mixer.prepare);
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
          await pumpEventQueue();
          expect(bloc.state.videos, cached);
          expect(bloc.state.paginationCursor, isNull);
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(bloc.state.videos, [
            ...cached,
            ...fresh.take(3),
            tutorial,
            ...fresh.skip(3),
          ]);
        },
      );

      test('Home tab return reopens New even after a recent load', () async {
        final watched = _video('a' * 64).copyWith(createdAt: 2000);
        final older = _video('b' * 64).copyWith(
          createdAt: 1000,
          pubkey: '1' * 64,
        );
        final newest = _video('c' * 64).copyWith(createdAt: 3000);
        var reads = 0;
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            revalidate: true,
          ),
        ).thenAnswer((_) async {
          if (reads++ == 0) return HomeFeedResult(videos: [watched, older]);
          return HomeFeedResult(videos: [newest, watched, older]);
        });
        final bloc = buildBloc(autoRefreshMinInterval: const Duration(days: 1));
        addTearDown(bloc.close);

        bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
        await pumpEventQueue();
        expect(bloc.state.videos, [watched, older]);
        bloc.add(const VideoFeedActiveIndexChanged(1));
        await pumpEventQueue();
        expect(bloc.state.currentIndex, 1);

        bloc.add(const VideoFeedAutoRefreshRequested());
        await pumpEventQueue();
        expect(reads, 1);

        bloc.add(const VideoFeedAutoRefreshRequested.homeTabReturn());
        await pumpEventQueue();
        expect(bloc.state.videos, [newest, watched, older]);
        expect(bloc.state.currentIndex, 0);
        expect(reads, 2);
      });

      feedBlocTest(
        'Home tab return preserves playback in For You',
        build: buildBloc,
        seed: () => VideoFeedBlocState(
          status: VideoFeedStatus.success,
          videos: [_video('first'), _video('active')],
          currentIndex: 1,
        ),
        act: (bloc) => bloc.add(
          const VideoFeedAutoRefreshRequested.homeTabReturn(),
        ),
        expect: () => <VideoFeedBlocState>[],
        verify: (bloc) {
          expect(bloc.state.videos[bloc.state.currentIndex].id, 'active');
        },
      );

      test(
        'starts New in publication order despite an old resume window',
        () async {
          final cached = _video('a' * 64).copyWith(createdAt: 1000);
          final watched = _video('b' * 64).copyWith(createdAt: 2000);
          final newest = _video('c' * 64).copyWith(createdAt: 3000);
          when(() => homeFeedCache.readVideos(pubkey: null, mode: 'latest'))
              .thenAnswer((_) async => [cached]);
          when(
            () => videosRepository.getNewVideos(
              until: any(named: 'until'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((_) => freshResult.future);
          final bloc = buildBloc();
          addTearDown(bloc.close);

          bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
          await pumpEventQueue();
          final initialVideos = bloc.state.videos;
          freshResult.complete(
            HomeFeedResult(videos: [newest, watched, cached]),
          );
          await pumpEventQueue();

          expect(initialVideos, isEmpty);
          expect(bloc.state.videos, [newest, watched]);
          expect(bloc.state.currentIndex, 0);
        },
      );

      test(
        'late New pagination cannot replace a revalidated cursor',
        () async {
          final initial = _video(''.padLeft(64, 'a')).copyWith(createdAt: 1000);
          final fresh = _video(''.padLeft(64, 'b')).copyWith(createdAt: 9000);
          final stale = _video(''.padLeft(64, 'c')).copyWith(createdAt: 999);
          final next = _video(''.padLeft(64, 'd')).copyWith(
            createdAt: 8999,
            pubkey: '1' * 64,
          );
          final oldPage = Completer<HomeFeedResult>();
          final oldPageStarted = Completer<void>();
          var firstPageReads = 0;
          when(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              cursor: any(named: 'cursor'),
              skipCache: any(named: 'skipCache'),
              revalidate: any(named: 'revalidate'),
            ),
          ).thenAnswer((call) {
            if (call.namedArguments[#revalidate] == true) {
              if (firstPageReads++ == 0) {
                return Future.value(
                  HomeFeedResult(videos: [initial], hasMore: true),
                );
              }
              return freshResult.future;
            }
            if (call.namedArguments[#cursor] == 'p:fresh') {
              expect(call.namedArguments[#until], isNull);
              return Future.value(
                HomeFeedResult(videos: [next], hasMore: false),
              );
            }
            expect(call.namedArguments[#until], 1000);
            oldPageStarted.complete();
            return oldPage.future;
          });
          final bloc = buildBloc();
          addTearDown(bloc.close);
          final initialReady = bloc.stream.firstWhere(
            (s) => s.videos.isNotEmpty,
          );
          bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
          await initialReady;
          bloc.add(const VideoFeedLoadMoreRequested());
          await oldPageStarted.future;

          final freshReady = bloc.stream.firstWhere(
            (s) => s.paginationCursor == 'p:fresh',
          );
          bloc.add(const VideoFeedAutoRefreshRequested());
          freshResult.complete(
            HomeFeedResult(
              videos: [fresh],
              hasMore: true,
              paginationCursor: 'p:fresh',
            ),
          );
          await freshReady;
          oldPage.complete(
            HomeFeedResult(
              videos: [stale],
              hasMore: true,
              paginationCursor: 'p:old',
            ),
          );
          await pumpEventQueue();

          expect(bloc.state.paginationCursor, 'p:fresh');
          expect(bloc.state.videos.map((v) => v.id), [fresh.id]);
          expect(bloc.state.isLoadingMore, isFalse);

          final nextReady = bloc.stream.firstWhere((s) => !s.hasMore);
          bloc.add(const VideoFeedLoadMoreRequested());
          await nextReady;
          expect(bloc.state.videos.map((v) => v.id), [
            fresh.id,
            next.id,
          ]);
        },
      );

      test(
        'reads the first Following page from the cached window and resumes '
        'on the fresh cursor',
        () async {
          final cached = _video(''.padLeft(64, 'a'));
          final fresh = _video(''.padLeft(64, 'b'));
          final next = _video(''.padLeft(64, 'c'));
          when(() => followRepository.followingPubkeys).thenReturn(['author']);
          when(
            () => followRepository.followingStream,
          ).thenAnswer((_) => BehaviorSubject.seeded(['author']));
          when(
            () => homeFeedCache.readVideos(pubkey: null, mode: 'following'),
          ).thenAnswer((_) async => [cached]);
          final requestedCursors = <String?>[];
          when(
            () => videosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((call) {
            final cursor = call.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            if (cursor == null) return freshResult.future;
            return Future.value(HomeFeedResult(videos: [next], hasMore: false));
          });
          final bloc = buildBloc();
          addTearDown(bloc.close);
          final cachedReady = bloc.stream.firstWhere(
            (s) => s.videos.isNotEmpty,
          );
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await cachedReady;

          // The cached window carries no cursor, and Following has no `until`
          // fallback, so the load-more reads the first page again.
          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(requestedCursors, equals([null, null]));
          expect(bloc.state.hasMore, isTrue);

          final freshReady = bloc.stream.firstWhere(
            (s) => s.paginationCursor == 'p:fresh',
          );
          freshResult.complete(
            HomeFeedResult(
              videos: [fresh],
              hasMore: true,
              paginationCursor: 'p:fresh',
            ),
          );
          await freshReady;
          expect(bloc.state.hasMore, isTrue);

          final nextReady = bloc.stream.firstWhere(
            (s) => s.videos.any((v) => v.id == next.id),
          );
          bloc.add(const VideoFeedLoadMoreRequested());
          await nextReady;
          expect(requestedCursors, equals([null, null, 'p:fresh']));
        },
      );

      test(
        'keeps paging Following when the fresh first load fails on the '
        'cached window',
        () async {
          final cached = _video(''.padLeft(64, 'a'));
          final fresh = _video(''.padLeft(64, 'b'));
          final next = _video(''.padLeft(64, 'c'));
          when(() => followRepository.followingPubkeys).thenReturn(['author']);
          when(
            () => followRepository.followingStream,
          ).thenAnswer((_) => BehaviorSubject.seeded(['author']));
          when(
            () => homeFeedCache.readVideos(pubkey: null, mode: 'following'),
          ).thenAnswer((_) async => [cached]);
          final requestedCursors = <String?>[];
          when(
            () => videosRepository.getHomeFeedVideos(
              authors: any(named: 'authors'),
              videoRefs: any(named: 'videoRefs'),
              userPubkey: any(named: 'userPubkey'),
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((call) {
            final cursor = call.namedArguments[#cursor] as String?;
            requestedCursors.add(cursor);
            if (requestedCursors.length == 1) {
              return Future.error(Exception('offline'));
            }
            if (cursor == null) {
              return Future.value(
                HomeFeedResult(
                  videos: [cached, fresh],
                  hasMore: true,
                  paginationCursor: 'p:fresh',
                ),
              );
            }
            return Future.value(HomeFeedResult(videos: [next], hasMore: false));
          });
          final bloc = buildBloc();
          addTearDown(bloc.close);
          bloc.add(const VideoFeedStarted(mode: FeedMode.following));
          await pumpEventQueue();
          // The failed fresh load leaves the cached window on screen.
          expect(bloc.state.videos.map((v) => v.id), equals([cached.id]));
          expect(bloc.state.paginationCursor, isNull);

          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(
            bloc.state.videos.map((v) => v.id),
            equals([cached.id, fresh.id]),
          );
          expect(bloc.state.paginationCursor, equals('p:fresh'));
          expect(bloc.state.hasMore, isTrue);

          bloc.add(const VideoFeedLoadMoreRequested());
          await pumpEventQueue();
          expect(requestedCursors, equals([null, null, 'p:fresh']));
          expect(bloc.state.videos.last.id, equals(next.id));
        },
      );

      // The regression this pins (#7719): `_onStarted` used to call
      // `_loadVideos` with the default `skipCache: false`, so the fetch that
      // exists to refresh the feed was itself answered from the repository's
      // in-memory cache — which carries no TTL for the home, latest, and
      // recommended first-page entries. Reopening the app served hours-old
      // videos until the user pulled to refresh.
      //
      // The fetch revalidates (cache-read bypass) rather than full
      // `skipCache`, because `skipCache` on New also triggers the
      // pull-to-refresh relay merge, which does not belong on session start.
      feedBlocTest(
        'revalidates past the cache on start so a reopen is not stale',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.latest));
          await bloc.stream.firstWhere(
            (state) =>
                state.source.mode == FeedMode.latest &&
                state.status == VideoFeedStatus.success,
          );
        },
        verify: (_) {
          final captured = verify(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: captureAny(named: 'skipCache'),
              revalidate: true,
            ),
          ).captured;
          expect(captured, [isFalse]);
          // Any additional call would mean the cache-answerable variant also
          // ran; exactly one fetch, and it revalidated past the cache.
          verifyNoMoreInteractions(videosRepository);
        },
      );

      // Switching *to* a mode mid-session reaches the feed through
      // `_selectSource`, a second route to the same stale page: the cache it
      // reads has no TTL either. Fixing only the cold start left #7719's
      // symptom alive here.
      feedBlocTest(
        'revalidates past the cache when the user switches modes',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
          await bloc.stream.firstWhere(
            (state) =>
                state.source.mode == FeedMode.classic &&
                state.status == VideoFeedStatus.success,
          );
          bloc.add(const VideoFeedModeChanged(FeedMode.latest));
          await bloc.stream.firstWhere(
            (state) =>
                state.source.mode == FeedMode.latest &&
                state.status == VideoFeedStatus.success,
          );
        },
        verify: (_) {
          final captured = verify(
            () => videosRepository.getNewVideos(
              limit: any(named: 'limit'),
              until: any(named: 'until'),
              skipCache: captureAny(named: 'skipCache'),
              revalidate: true,
            ),
          ).captured;
          expect(captured, [isFalse]);
        },
      );

      for (final resume in [false, true]) {
        feedBlocTest(
          resume
              ? 'reopens New at the newest post on foreground refresh'
              : 'reopens New at the newest post after switching feed modes',
          setUp: () {
            when(
              () => homeFeedCache.readVideos(pubkey: null, mode: 'latest'),
            ).thenAnswer((_) async => [_video('old-resume')]);
            when(
              () => videosRepository.getNewVideos(
                limit: any(named: 'limit'),
                until: any(named: 'until'),
                skipCache: any(named: 'skipCache'),
                revalidate: any(named: 'revalidate'),
              ),
            ).thenAnswer((_) => freshResult.future);
          },
          build: buildBloc,
          seed: () => VideoFeedBlocState(
            status: VideoFeedStatus.success,
            mode: resume ? FeedMode.latest : FeedMode.classic,
            videos: [_video('previous-source'), _video('previous-next')],
            currentIndex: 1,
            feedSessionRevision: 4,
          ),
          act: (bloc) async {
            bloc.add(
              resume
                  ? const VideoFeedAutoRefreshRequested()
                  : const VideoFeedModeChanged(FeedMode.latest),
            );
            await pumpEventQueue();
            freshResult.complete(
              HomeFeedResult(
                videos: [
                  _video('newest').copyWith(createdAt: 3000),
                  _video('already-watched').copyWith(createdAt: 2000),
                ],
              ),
            );
          },
          expect: () => [
            isA<VideoFeedBlocState>()
                .having((state) => state.mode, 'mode', FeedMode.latest)
                .having(
                  (state) => state.status,
                  'status',
                  VideoFeedStatus.loading,
                )
                .having((state) => state.videos, 'videos', isEmpty),
            isA<VideoFeedBlocState>()
                .having((state) => state.mode, 'mode', FeedMode.latest)
                .having((state) => state.feedSessionRevision, 'feed session', 5)
                .having(
                  (state) => state.status,
                  'status',
                  VideoFeedStatus.success,
                )
                .having((state) => state.currentIndex, 'index', 0)
                .having(
                  (state) => state.videos.map((video) => video.id),
                  'newest-first videos',
                  ['newest', 'already-watched'],
                ),
          ],
          verify: (_) {
            verify(
              () => videosRepository.getNewVideos(
                limit: any(named: 'limit'),
                until: any(named: 'until'),
                revalidate: true,
              ),
            ).called(1);
          },
        );
      }

      // For You start revalidates without `skipCache`: `skipCache` would
      // draw a new recommendation session seed and reshuffle the session,
      // which is reserved for explicit pull-to-refresh.
      feedBlocTest(
        'revalidates For You on start without reseeding the session',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedStarted());
          await bloc.stream.firstWhere(
            (state) =>
                state.source.mode == FeedMode.forYou &&
                state.status == VideoFeedStatus.success,
          );
        },
        verify: (_) {
          final captured = verify(
            () => videosRepository.getRecommendedVideos(
              userPubkey: any(named: 'userPubkey'),
              until: any(named: 'until'),
              skipCache: captureAny(named: 'skipCache'),
              revalidate: true,
            ),
          ).captured;
          expect(captured, [isFalse]);
        },
      );

      // Classics keeps its deliberate 15-minute first-page cache on start:
      // re-entry within the TTL resumes the same stable opening instead of
      // re-shuffling, so the bloc must not bypass or revalidate it.
      feedBlocTest(
        'keeps the Classics first-page cache on start',
        build: buildBloc,
        act: (bloc) async {
          bloc.add(const VideoFeedStarted(mode: FeedMode.classic));
          await bloc.stream.firstWhere(
            (state) =>
                state.source.mode == FeedMode.classic &&
                state.status == VideoFeedStatus.success,
          );
        },
        verify: (_) {
          final captured = verify(
            () => videosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: captureAny(named: 'skipCache'),
              archiveOnly: true,
            ),
          ).captured;
          expect(captured, [isFalse]);
          verifyNever(
            () => videosRepository.getClassicVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
              skipCache: true,
              archiveOnly: true,
            ),
          );
        },
      );
    });
  });
}
