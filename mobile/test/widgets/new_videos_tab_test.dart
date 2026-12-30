import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/explore_tabs/explore_tabs_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/new_videos_feed_provider.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/feed_refresh_control.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/new_videos_tab.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/screen_load_recorder.dart';
import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _SwitchableEnvironment extends CurrentEnvironmentNotifier {
  @override
  EnvironmentConfig build() => EnvironmentConfig.production;

  void switchToLocal() {
    state = const EnvironmentConfig(environment: AppEnvironment.local);
  }
}

void main() {
  group('NewVideosTab', () {
    late _MockVideosRepository videosRepository;
    late _MockVideoEventService videoEventService;
    late _MockContentBlocklistRepository blocklistRepository;

    setUp(() {
      videosRepository = _MockVideosRepository();
      videoEventService = _MockVideoEventService();
      blocklistRepository = _MockContentBlocklistRepository();

      when(
        () => videosRepository.getNewVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer(
        (_) async => HomeFeedResult(videos: [_video('new-video')]),
      );
      when(
        () => videosRepository.getPopularVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
          fetchMultiplier: any(named: 'fetchMultiplier'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer((_) async => [_video('popular-video')]);
      stubVideoVisibility(videosRepository);
      when(
        () => blocklistRepository.shouldFilterFromFeeds(any()),
      ).thenReturn(false);
    });

    void usePhoneViewport(WidgetTester tester) {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    group('pages too short to scroll', () {
      Widget tab({bool ready = true}) => testMaterialApp(
        additionalOverrides: [
          appReadyProvider.overrideWithValue(ready),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          videoEventServiceProvider.overrideWithValue(videoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            blocklistRepository,
          ),
        ],
        home: const Scaffold(body: NewVideosTab()),
      );

      List<String?> stubLatest({
        required List<VideoEvent> initial,
        bool failNext = false,
        Future<void>? initialReady,
      }) {
        final requests = <String?>[];
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requests.add(cursor);
          if (cursor == null) {
            await initialReady;
            return HomeFeedResult(
              videos: initial,
              hasMore: true,
              paginationCursor: 'next-page',
            );
          }
          if (failNext) throw Exception('offline');
          return HomeFeedResult(videos: [_video('next')], hasMore: false);
        });
        return requests;
      }

      for (final count in [0, 1]) {
        testWidgets(
          'Latest continues with $count visible videos without a gesture',
          (tester) async {
            usePhoneViewport(tester);
            final initial = [if (count == 1) _video('first')];
            final requests = stubLatest(initial: initial);
            await tester.pumpWidget(tab());
            await tester.pumpAndSettle();

            expect(requests, [null, 'next-page']);
            final grid = tester.widget<ComposableVideoGrid>(
              find.byType(ComposableVideoGrid),
            );
            expect(grid.videos.map((video) => video.id), [
              if (count == 1) 'first',
              'next',
            ]);
            expect(grid.hasMoreContent, isFalse);
          },
        );
      }

      testWidgets('does not retry a failed page automatically', (tester) async {
        usePhoneViewport(tester);
        final requests = stubLatest(initial: [_video('first')], failNext: true);
        await tester.pumpWidget(tab());
        await tester.pumpAndSettle();
        expect(requests, [null, 'next-page']);
        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(grid.videos.single.id, 'first');
        expect(grid.hasMoreContent, isTrue);
      });

      testWidgets('fills the grid again after a reload shortens it', (
        tester,
      ) async {
        usePhoneViewport(tester);
        final requests = <String?>[];
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requests.add(cursor);
          return cursor == null
              ? HomeFeedResult(
                  videos: [_video('first')],
                  hasMore: true,
                  paginationCursor: 'next-page',
                )
              : HomeFeedResult(
                  videos: List.generate(
                    30,
                    (i) => _video('post-$i').copyWith(pubkey: 'creator-$i'),
                  ),
                  hasMore: true,
                  paginationCursor: 'last-page',
                );
        });
        await tester.pumpWidget(tab());
        await tester.pumpAndSettle();
        expect(requests, [null, 'next-page']);

        // A new block or mute reloads the feed from its short first page.
        ProviderScope.containerOf(
          tester.element(find.byType(NewVideosTab)),
        ).read(blocklistVersionProvider.notifier).increment();
        await tester.pumpAndSettle();

        expect(requests, [null, 'next-page', null, 'next-page']);
        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(grid.videos, hasLength(31));
      });

      testWidgets('continues after a refresh overtakes the next page', (
        tester,
      ) async {
        usePhoneViewport(tester);
        final overtaken = Completer<HomeFeedResult>();
        final requests = <String?>[];
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requests.add(cursor);
          if (cursor == null) {
            return HomeFeedResult(
              videos: [_video('first')],
              hasMore: true,
              paginationCursor: 'next-page',
            );
          }
          if (requests.length == 2) return overtaken.future;
          return HomeFeedResult(videos: [_video('next')], hasMore: false);
        });
        await tester.pumpWidget(tab());
        for (var i = 0; i < 10 && requests.length < 2; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(requests, [null, 'next-page']);

        await tester
            .widget<FeedRefreshControl>(find.byType(FeedRefreshControl))
            .onRefresh();
        await tester.pump(const Duration(milliseconds: 100));
        overtaken.complete(const HomeFeedResult(videos: [], hasMore: false));
        await tester.pumpAndSettle();

        expect(requests, [null, 'next-page', null, 'next-page']);
        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(grid.videos.map((video) => video.id), ['first', 'next']);
      });

      testWidgets('scrolling during a reload logs one page load', (
        tester,
      ) async {
        usePhoneViewport(tester);
        final reload = Completer<void>();
        final requests = <String?>[];
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requests.add(cursor);
          if (cursor != null) {
            return HomeFeedResult(videos: [_video('next')], hasMore: false);
          }
          if (requests.length > 1) await reload.future;
          return HomeFeedResult(
            videos: List.generate(
              30,
              (i) => _video('post-$i').copyWith(pubkey: 'creator-$i'),
            ),
            hasMore: true,
            paginationCursor: 'next-page',
          );
        });
        await tester.pumpWidget(tab());
        await tester.pumpAndSettle();
        await LogCaptureService().clearAllLogs();

        ProviderScope.containerOf(
          tester.element(find.byType(NewVideosTab)),
        ).read(blocklistVersionProvider.notifier).increment();
        await tester.pump();
        await tester.timedDrag(
          find.byType(CustomScrollView),
          const Offset(0, -4000),
          const Duration(seconds: 1),
        );
        reload.complete();
        await tester.pumpAndSettle();

        expect(requests, [null, null, 'next-page']);
        expect(
          LogCaptureService().getRecentLogs().where(
            (log) => log.message.contains('Loading more'),
          ),
          hasLength(1),
        );
      });

      testWidgets('does not fetch until the app is ready', (tester) async {
        final requests = stubLatest(initial: []);
        await tester.pumpWidget(tab(ready: false));
        await tester.pumpAndSettle();
        expect(requests, isEmpty);
      });

      testWidgets('does not load page two while page one loads', (
        tester,
      ) async {
        usePhoneViewport(tester);
        final pageOne = Completer<void>();
        final requests = stubLatest(
          initial: List.generate(
            10,
            (i) => _video('post-$i').copyWith(pubkey: 'creator-$i'),
          ),
          initialReady: pageOne.future,
        );
        // The empty grid is on screen before the app is ready.
        await tester.pumpWidget(tab(ready: false));
        await tester.pumpAndSettle();
        await tester.pumpWidget(tab());
        await tester.pumpAndSettle();
        pageOne.complete();
        await tester.pumpAndSettle();
        expect(requests, [null]);
      });

      testWidgets('does not prefetch a full grid at rest', (tester) async {
        usePhoneViewport(tester);
        final requests = stubLatest(
          initial: List.generate(
            10,
            (i) => _video('post-$i').copyWith(pubkey: 'creator-$i'),
          ),
        );
        await tester.pumpWidget(tab());
        await tester.pumpAndSettle();
        expect(requests, [null]);
        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(grid.videos, hasLength(10));
      });
    });

    group('when filters hide every video', () {
      Widget tab() => testMaterialApp(
        additionalOverrides: [
          appReadyProvider.overrideWithValue(true),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          videoEventServiceProvider.overrideWithValue(videoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            blocklistRepository,
          ),
        ],
        home: const Scaffold(body: NewVideosTab()),
      );

      const filteredPage = HomeFeedResult(
        videos: [],
        hiddenReasons: {FeedHiddenReason.camera},
        hasMore: false,
      );

      testWidgets('continues to the next page without a gesture', (
        tester,
      ) async {
        usePhoneViewport(tester);
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer(
          (call) async => call.namedArguments[#cursor] == null
              ? const HomeFeedResult(
                  videos: [],
                  hiddenReasons: {FeedHiddenReason.camera},
                  hasMore: true,
                  paginationCursor: 'next-page',
                )
              : HomeFeedResult(videos: [_video('next')], hasMore: false),
        );

        await tester.pumpWidget(tab());
        await tester.pumpAndSettle();

        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(grid.videos.map((video) => video.id), ['next']);
        expect(find.byType(FilteredFeedNotice), findsNothing);
      });

      testWidgets('Retry shows progress until the server answers', (
        tester,
      ) async {
        usePhoneViewport(tester);
        final answer = Completer<HomeFeedResult>();
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer(
          (call) => call.namedArguments[#skipCache] == true
              ? answer.future
              : Future.value(filteredPage),
        );
        await tester.pumpWidget(tab());
        await tester.pumpAndSettle();
        final progress = find.descendant(
          of: find.byType(FilteredFeedNotice),
          matching: find.byType(DivineCircularProgressIndicator),
        );
        expect(progress, findsNothing);

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.feedRetry));
        await tester.pump();
        expect(progress, findsOneWidget);

        answer.complete(HomeFeedResult(videos: [_video('found')]));
        await tester.pumpAndSettle();
        expect(find.byType(FilteredFeedNotice), findsNothing);
      });

      testWidgets('pulling down asks the server again', (tester) async {
        usePhoneViewport(tester);
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenAnswer((_) async => filteredPage);
        await tester.pumpWidget(tab());
        await tester.pumpAndSettle();

        await tester.fling(
          find.byType(FilteredFeedNotice),
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();

        verify(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            skipCache: true,
          ),
        ).called(1);
      });
    });

    testWidgets('loads newest videos instead of popular videos', (
      tester,
    ) async {
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            appReadyProvider.overrideWithValue(true),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
          ],
          home: const Scaffold(body: NewVideosTab()),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('No videos in Latest'), findsNothing);
      verify(
        () => videosRepository.getNewVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
          skipCache: any(named: 'skipCache'),
        ),
      ).called(1);
      verifyNever(
        () => videosRepository.getPopularVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
          fetchMultiplier: any(named: 'fetchMultiplier'),
          skipCache: any(named: 'skipCache'),
        ),
      );
    });

    testWidgets('tapping a video opens its fullscreen route', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: NewVideosTab()),
          ),
          GoRoute(
            path: PooledFullscreenVideoFeedScreen.path,
            builder: (context, state) => Scaffold(
              body: Text(
                'opened video '
                '${state.uri.queryParameters[PooledFullscreenVideoFeedScreen.videoQueryParameter]}'
                ' from tile '
                '${(state.extra! as PooledFullscreenVideoFeedArgs).tileOrigin?.videoId}',
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        testProviderScope(
          additionalOverrides: [
            appReadyProvider.overrideWithValue(true),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(VideoTileThumbnailBoundary));
      await tester.pumpAndSettle();

      // The player grows out of the tapped tile.
      expect(
        find.text('opened video new-video from tile new-video'),
        findsOneWidget,
      );
      router.dispose();
    });

    testWidgets('pull-to-refresh bypasses repository cache on retry', (
      tester,
    ) async {
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            appReadyProvider.overrideWithValue(true),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
          ],
          home: const Scaffold(body: NewVideosTab()),
        ),
      );

      await tester.pumpAndSettle();

      final refreshIndicator = tester.widget<RefreshIndicator>(
        find.byType(RefreshIndicator),
      );
      await refreshIndicator.onRefresh();
      await tester.pumpAndSettle();

      verify(
        () => videosRepository.getNewVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
        ),
      ).called(1);
      verify(
        () => videosRepository.getNewVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
          skipCache: true,
        ),
      ).called(1);
    });

    group('Explore load telemetry', () {
      late ScreenLoadRecorder recorder;
      late ExploreTabsCubit exploreTabs;

      setUp(() {
        recorder = ScreenLoadRecorder();
        exploreTabs = ExploreTabsCubit(
          screenAnalytics: ScreenAnalyticsService(
            history: PageLoadHistory(),
            sink: const NoOpAnalyticsEventSink(),
          ),
          loadTelemetry: recorder.telemetry(AnalyticsSurface.explore),
        )..trackScreenLoad(initialTabName: exploreDefaultTabName);
        addTearDown(exploreTabs.close);
      });

      Future<void> pumpTab(WidgetTester tester) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              appReadyProvider.overrideWithValue(true),
              videosRepositoryProvider.overrideWithValue(videosRepository),
              videoEventServiceProvider.overrideWithValue(videoEventService),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
            ],
            home: BlocProvider.value(
              value: exploreTabs,
              child: const Scaffold(body: NewVideosTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('reports the grid it shows to Explore', (tester) async {
        await pumpTab(tester);

        expect(recorder.results, [SurfaceLoadResult.success]);
        expect(
          recorder.loads.single,
          containsPair(AnalyticsParam.itemCount, 1),
        );
      });

      testWidgets('reports a failed first page as a failure', (tester) async {
        when(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
          ),
        ).thenThrow(Exception('offline'));

        await pumpTab(tester);

        expect(recorder.results, [SurfaceLoadResult.failure]);
      });
    });

    group('New feed', () {
      Widget buildNewTab() => testMaterialApp(
        additionalOverrides: [
          appReadyProvider.overrideWithValue(true),
          videosRepositoryProvider.overrideWithValue(videosRepository),
          videoEventServiceProvider.overrideWithValue(videoEventService),
          contentBlocklistRepositoryProvider.overrideWithValue(
            blocklistRepository,
          ),
        ],
        home: const Scaffold(
          body: NewVideosTab(feed: PublicationFeed.newCreators),
        ),
      );

      testWidgets('fills a short New Diviners grid across multiple pages', (
        tester,
      ) async {
        usePhoneViewport(tester);
        final requests = <String?>[];
        when(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer((invocation) async {
          final cursor = invocation.namedArguments[#cursor] as String?;
          requests.add(cursor);
          return switch (cursor) {
            null => const HomeFeedResult(
              videos: [],
              paginationCursor: 'second',
              hasMore: true,
            ),
            'second' => HomeFeedResult(
              videos: [_video('first-visible')],
              paginationCursor: 'third',
              hasMore: true,
            ),
            _ => HomeFeedResult(videos: [_video('last')], hasMore: false),
          };
        });

        await tester.pumpWidget(buildNewTab());
        await tester.pumpAndSettle();

        expect(requests, [null, 'second', 'third']);
        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(grid.videos.map((video) => video.id), ['first-visible', 'last']);
      });

      testWidgets('loads new-creator videos instead of Latest', (
        tester,
      ) async {
        when(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(videos: [_video('debut-video')]),
        );

        await tester.pumpWidget(buildNewTab());
        await tester.pumpAndSettle();

        final grid = tester.widget<ComposableVideoGrid>(
          find.byType(ComposableVideoGrid),
        );
        expect(grid.videos.map((v) => v.id), ['debut-video']);
        verifyNever(
          () => videosRepository.getNewVideos(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            skipCache: any(named: 'skipCache'),
          ),
        );
      });

      testWidgets('shows the New Diviners empty state, not the Latest one', (
        tester,
      ) async {
        when(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer((_) async => const HomeFeedResult(videos: []));

        await tester.pumpWidget(buildNewTab());
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.newDivinersTabEmptyTitle), findsOneWidget);
        expect(find.text(l10n.latestVideosTabEmptyTitle), findsNothing);
      });

      testWidgets(
        'shows a failed first page as an error, and a refresh retries it',
        (tester) async {
          var attempts = 0;
          when(
            () => videosRepository.getNewCreatorVideos(
              limit: any(named: 'limit'),
              cursor: any(named: 'cursor'),
            ),
          ).thenAnswer((_) async {
            if (attempts++ == 0) throw Exception('offline');
            return HomeFeedResult(videos: [_video('debut-video')]);
          });

          await tester.pumpWidget(buildNewTab());
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.feedFailedToLoadVideos), findsOneWidget);
          expect(find.text(l10n.newDivinersTabEmptyTitle), findsNothing);

          await tester
              .widget<FeedRefreshControl>(find.byType(FeedRefreshControl))
              .onRefresh();
          await tester.pumpAndSettle();

          expect(find.text(l10n.feedFailedToLoadVideos), findsNothing);
          final grid = tester.widget<ComposableVideoGrid>(
            find.byType(ComposableVideoGrid),
          );
          expect(grid.videos.map((v) => v.id), ['debut-video']);
        },
      );

      testWidgets('hides the previous API videos while another API loads', (
        tester,
      ) async {
        when(
          () => videosRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer(
          (_) async => HomeFeedResult(videos: [_video('production-video')]),
        );
        final localRepository = _MockVideosRepository();
        stubVideoVisibility(localRepository);
        final localFirstPage = Completer<HomeFeedResult>();
        when(
          () => localRepository.getNewCreatorVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
          ),
        ).thenAnswer((_) => localFirstPage.future);
        final environment = _SwitchableEnvironment();

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              appReadyProvider.overrideWithValue(true),
              currentEnvironmentProvider.overrideWith(() => environment),
              videosRepositoryProvider.overrideWith(
                (ref) => ref.watch(currentEnvironmentProvider).isProduction
                    ? videosRepository
                    : localRepository,
              ),
              videoEventServiceProvider.overrideWithValue(videoEventService),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
            ],
            home: const Scaffold(
              body: NewVideosTab(feed: PublicationFeed.newCreators),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
              .videos
              .map((v) => v.id),
          ['production-video'],
        );

        environment.switchToLocal();
        await tester.pump();

        // The production page must not stay on screen as the local API's.
        expect(find.byType(ComposableVideoGrid), findsNothing);

        localFirstPage.complete(
          HomeFeedResult(videos: [_video('local-video')]),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
              .videos
              .map((v) => v.id),
          ['local-video'],
        );
      });
    });

    testWidgets('shows a failed Latest first page as an error, not as empty', (
      tester,
    ) async {
      when(
        () => videosRepository.getNewVideos(
          limit: any(named: 'limit'),
          until: any(named: 'until'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenThrow(Exception('offline'));

      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            appReadyProvider.overrideWithValue(true),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            videoEventServiceProvider.overrideWithValue(videoEventService),
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
          ],
          home: const Scaffold(body: NewVideosTab()),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.feedFailedToLoadVideos), findsOneWidget);
      expect(find.text(l10n.latestVideosTabEmptyTitle), findsNothing);
      expect(find.byType(ComposableVideoGrid), findsNothing);
    });
  });
}

VideoEvent _video(String id) {
  return VideoEvent(
    id: id,
    pubkey: 'test-pubkey',
    createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
    content: 'Test video',
    timestamp: DateTime(2026),
    videoUrl: 'https://example.com/$id.mp4',
    thumbnailUrl: 'https://example.com/$id.jpg',
  );
}
