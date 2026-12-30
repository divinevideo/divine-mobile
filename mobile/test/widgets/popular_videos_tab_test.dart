import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:clock/clock.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:go_router/go_router.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/popular_videos_tab.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';

class _MockHashtagRepository extends Mock implements HashtagRepository {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockErrorAnalyticsTracker extends Mock
    implements ErrorAnalyticsTracker {}

void main() {
  group(PopularVideosTab, () {
    late _MockVideosRepository videosRepository;
    late _MockVideoEventService videoEventService;
    late _MockContentBlocklistRepository blocklistRepository;

    setUpAll(() {
      registerFallbackValue(PopularVideosVariant.native);
    });

    // The grid paints thumbnails through VineCachedImage, which resolves
    // against the process-global openVineImageCache. That lookup answers off a
    // real file read and then arms a 10s cleanup timer inside the fake-async
    // zone, and a pending timer fails the test on the widget-tree teardown
    // assert. Stub the cache (#5158 seam) so no real cache-manager work runs
    // here at all.
    setUp(() => debugImageCacheOverride = createMockMediaCacheManager());
    tearDown(() => debugImageCacheOverride = null);

    setUp(() {
      videosRepository = _MockVideosRepository();
      videoEventService = _MockVideoEventService();
      blocklistRepository = _MockContentBlocklistRepository();

      stubVideoVisibility(videosRepository);
      when(
        () => blocklistRepository.shouldFilterFromFeeds(any()),
      ).thenReturn(false);
    });

    group('current trending hashtags', () {
      late _MockHashtagRepository hashtagRepository;

      setUp(() {
        hashtagRepository = _MockHashtagRepository();
        when(
          () => videosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) async => _popularPage([]));
      });

      Future<void> pumpTab(
        WidgetTester tester, {
        HashtagRepository? repository,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              appReadyProvider.overrideWithValue(true),
              videosRepositoryProvider.overrideWithValue(videosRepository),
              videoEventServiceProvider.overrideWithValue(videoEventService),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
              hashtagRepositoryProvider.overrideWithValue(
                repository ?? hashtagRepository,
              ),
            ],
            home: const Scaffold(body: PopularVideosTab()),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('replaces the loading state with live ranked hashtags', (
        tester,
      ) async {
        final response = Completer<List<TrendingHashtag>>();
        when(() => hashtagRepository.getTrendingHashtags())
            .thenAnswer((_) => response.future);

        await pumpTab(tester);
        expect(find.text('#funny'), findsNothing);
        expect(find.text('Loading hashtags...'), findsOneWidget);

        response.complete([
          TrendingHashtag(tag: 'today', videoCount: 3),
          TrendingHashtag(tag: 'newloops', videoCount: 2),
        ]);
        await tester.pumpAndSettle();

        expect(find.text('#today'), findsOneWidget);
        expect(find.text('#newloops'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('#today')).dx,
          lessThan(tester.getTopLeft(find.text('#newloops')).dx),
        );
        expect(find.text('Loading hashtags...'), findsNothing);
      });

      testWidgets(
        'refreshes trends with the grid and keeps real trends on error',
        (
          tester,
        ) async {
          when(() => hashtagRepository.getTrendingHashtags()).thenAnswer(
            (_) async => [TrendingHashtag(tag: 'today', videoCount: 3)],
          );
          when(() => hashtagRepository.getTrendingHashtags(forceRefresh: true))
              .thenAnswer(
                (_) async => [TrendingHashtag(tag: 'tomorrow', videoCount: 4)],
              );
          await pumpTab(tester);

          await tester
              .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
              .onRefresh!();
          await tester.pumpAndSettle();
          expect(find.text('#tomorrow'), findsOneWidget);
          expect(find.text('#today'), findsNothing);

          when(() => hashtagRepository.getTrendingHashtags(forceRefresh: true))
              .thenThrow(const FunnelcakeTimeoutException());
          await tester
              .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
              .onRefresh!();
          await tester.pumpAndSettle();
          expect(find.text('#tomorrow'), findsOneWidget);
          expect(find.text('#funny'), findsNothing);

          when(() => hashtagRepository.getTrendingHashtags(forceRefresh: true))
              .thenAnswer(
                (_) async => [TrendingHashtag(tag: 'recovered', videoCount: 5)],
              );
          await tester
              .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
              .onRefresh!();
          await tester.pumpAndSettle();
          expect(find.text('#recovered'), findsOneWidget);
        },
      );

      testWidgets('an initial request cannot overwrite a refreshed ranking', (
        tester,
      ) async {
        final client = _MockFunnelcakeApiClient();
        final initial = Completer<List<TrendingHashtag>>();
        final refreshed = Completer<List<TrendingHashtag>>();
        var requests = 0;
        when(client.fetchTrendingHashtags).thenAnswer((_) {
          requests++;
          return requests == 1 ? initial.future : refreshed.future;
        });
        final repository = HashtagRepository(funnelcakeApiClient: client);
        await pumpTab(tester, repository: repository);

        final refreshing = tester
            .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
            .onRefresh!();
        await tester.pump();
        refreshed.complete([TrendingHashtag(tag: 'fresh', videoCount: 4)]);
        await tester.pumpAndSettle();
        initial.complete([TrendingHashtag(tag: 'older', videoCount: 3)]);
        await refreshing;
        await tester.pumpAndSettle();

        expect(find.text('#fresh'), findsOneWidget);
        expect(find.text('#older'), findsNothing);
        final cached = await repository.getTrendingHashtags();
        expect(cached.map((h) => h.tag), ['fresh']);
      });

      testWidgets('keeps the source toggle usable when trends fail', (
        tester,
      ) async {
        when(() => hashtagRepository.getTrendingHashtags())
            .thenThrow(const FunnelcakeTimeoutException());
        await pumpTab(tester);

        expect(
          find.byKey(const Key('popular-feed-variant-toggle')),
          findsOneWidget,
        );
        expect(find.text('#funny'), findsNothing);
        expect(find.text('Loading hashtags...'), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });

    group('when filters hide every video', () {
      setUp(() {
        when(
          () => videosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer(
          (call) async =>
              call.namedArguments[#variant] == PopularVideosVariant.native
              ? const PopularVideosPage(
                  videos: [],
                  hasMore: false,
                  hiddenReasons: {FeedHiddenReason.camera},
                )
              : _popularPage([_video('popular-classic')]),
        );
      });

      Future<void> pumpTab(WidgetTester tester) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              trendingHashtagsProvider.overrideWith(_EmptyTrends.new),
              appReadyProvider.overrideWithValue(true),
              videosRepositoryProvider.overrideWithValue(videosRepository),
              videoEventServiceProvider.overrideWithValue(videoEventService),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
            ],
            home: const Scaffold(body: PopularVideosTab()),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FilteredFeedNotice), findsOneWidget);
      }

      testWidgets('the source toggle still leads to the other feed', (
        tester,
      ) async {
        await pumpTab(tester);

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.categoryGallerySortClassic));
        await tester.pumpAndSettle();

        expect(find.byType(FilteredFeedNotice), findsNothing);
        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      });

      testWidgets('a failed Retry says so and keeps the source toggle', (
        tester,
      ) async {
        await pumpTab(tester);
        when(
          () => videosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            variant: any(named: 'variant'),
            skipCache: true,
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenThrow(Exception('offline'));

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.feedRetry));
        await tester.pumpAndSettle();

        expect(find.text(l10n.popularVideosErrorTitle), findsOneWidget);
        expect(find.text(l10n.categoryGallerySortClassic), findsOneWidget);
      });

      testWidgets('pulling down asks the server again', (tester) async {
        await pumpTab(tester);

        await tester.fling(
          find.byType(FilteredFeedNotice),
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();

        verify(
          () => videosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            variant: PopularVideosVariant.native,
            skipCache: true,
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).called(1);
      });
    });

    testWidgets(
      'keeps the loaded grid on screen while the other variant loads',
      (
        tester,
      ) async {
        final classicCompleter = Completer<PopularVideosPage>();
        when(
          () => videosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) {
          final variant =
              invocation.namedArguments[#variant] as PopularVideosVariant;
          if (variant == PopularVideosVariant.native) {
            return Future.value(_popularPage([_video('popular-native')]));
          }
          return classicCompleter.future;
        });

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              trendingHashtagsProvider.overrideWith(_EmptyTrends.new),
              appReadyProvider.overrideWithValue(true),
              videosRepositoryProvider.overrideWithValue(videosRepository),
              videoEventServiceProvider.overrideWithValue(videoEventService),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
            ],
            home: const Scaffold(body: PopularVideosTab()),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey(PopularVideosVariant.native)),
          findsOneWidget,
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.categoryGallerySortClassic));
        await tester.pump();

        expect(
          find.byKey(const ValueKey(PopularVideosVariant.native)),
          findsOneWidget,
          reason:
              'The loaded page must stay on screen so the newly selected '
              'variant can cross-fade in.',
        );
        expect(find.byType(BrandedLoadingIndicator), findsNothing);
        expect(
          find.byKey(const ValueKey(PopularVideosVariant.classic)),
          findsNothing,
          reason:
              'The held page keeps the variant it was loaded for, so the '
              'arriving page gets a distinct key to cross-fade against. '
              'Keying it by the selected variant instead would re-key the '
              'still-native page on tap and skip the cross-fade entirely.',
        );

        classicCompleter.complete(_popularPage([_video('popular-classic')]));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 120));

        expect(
          find.byKey(const ValueKey(PopularVideosVariant.native)),
          findsOneWidget,
          reason:
              'Both pages must be mounted part-way through the transition. '
              'Without the AnimatedSwitcher the outgoing page is gone on the '
              'frame the new one arrives, which is the jump this fixes.',
        );
        expect(
          find.byKey(const ValueKey(PopularVideosVariant.classic)),
          findsOneWidget,
        );

        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey(PopularVideosVariant.classic)),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey(PopularVideosVariant.native)),
          findsNothing,
        );
      },
    );

    testWidgets('reports a slow variant switch once, not once per rebuild', (
      tester,
    ) async {
      var now = DateTime.utc(2026, 10, 4);
      await withClock(Clock(() => now), () async {
        final errorTracker = _MockErrorAnalyticsTracker();
        final classicCompleter = Completer<PopularVideosPage>();
        when(
          () => errorTracker.trackSlowOperation(
            operation: any(named: 'operation'),
            durationMs: any(named: 'durationMs'),
            thresholdMs: any(named: 'thresholdMs'),
            location: any(named: 'location'),
          ),
        ).thenReturn(null);

        when(
          () => videosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((invocation) {
          final variant =
              invocation.namedArguments[#variant] as PopularVideosVariant;
          if (variant == PopularVideosVariant.native) {
            return Future.value(_popularPage([_video('popular-native')]));
          }
          // Held open until the assertion so the switch stays in flight.
          return classicCompleter.future;
        });

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              trendingHashtagsProvider.overrideWith(_EmptyTrends.new),
              appReadyProvider.overrideWithValue(true),
              videosRepositoryProvider.overrideWithValue(videosRepository),
              videoEventServiceProvider.overrideWithValue(videoEventService),
              contentBlocklistRepositoryProvider.overrideWithValue(
                blocklistRepository,
              ),
            ],
            home: Scaffold(
              body: PopularVideosTab(
                errorTracker: errorTracker,
                slowLoadThresholdMs: 0,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Count only the variant switch, after the initial page has loaded.
        clearInteractions(errorTracker);

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.categoryGallerySortClassic));
        await tester.pump();

        now = now.add(const Duration(milliseconds: 20));

        // Stands in for any rebuild while the page is held — a provider tick,
        // a MediaQuery aspect change, a parent rebuild. The held-page branch
        // never clears _feedLoadStartTime, so each one reaches the report.
        for (var i = 0; i < 3; i++) {
          tester.element(find.byType(PopularVideosTab)).markNeedsBuild();
          await tester.pump();
        }

        verify(
          () => errorTracker.trackSlowOperation(
            operation: 'popular_feed_load',
            durationMs: any(named: 'durationMs'),
            thresholdMs: 0,
            location: 'explore_popular',
          ),
        ).called(1);

        classicCompleter.complete(_popularPage([_video('popular-classic')]));
        await tester.pumpAndSettle();
      });
    });

    group('opening a video', () {
      testWidgets('grows the player out of the tapped tile', (tester) async {
        when(
          () => videosRepository.getPopularVideosPage(
            limit: any(named: 'limit'),
            until: any(named: 'until'),
            cursor: any(named: 'cursor'),
            variant: any(named: 'variant'),
            skipCache: any(named: 'skipCache'),
            preferredLanguages: any(named: 'preferredLanguages'),
            viewerCountry: any(named: 'viewerCountry'),
          ),
        ).thenAnswer((_) async => _popularPage([_video('popular-video')]));
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) =>
                  const Scaffold(body: PopularVideosTab()),
            ),
            GoRoute(
              path: PooledFullscreenVideoFeedScreen.path,
              builder: (context, state) => Scaffold(
                body: Text(
                  'opened from tile '
                  '${(state.extra! as PooledFullscreenVideoFeedArgs).tileOrigin?.videoId}',
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          testProviderScope(
            additionalOverrides: [
              trendingHashtagsProvider.overrideWith(_EmptyTrends.new),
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

        expect(find.text('opened from tile popular-video'), findsOneWidget);
      });
    });
  });
}

PopularVideosPage _popularPage(List<VideoEvent> videos) {
  return PopularVideosPage(videos: videos, hasMore: true);
}

VideoEvent _video(String id) {
  const createdAt = 1742169600;
  return VideoEvent(
    id: id,
    pubkey: 'author-$id',
    createdAt: createdAt,
    content: 'video $id',
    timestamp: DateTime.fromMillisecondsSinceEpoch(createdAt * 1000),
    videoUrl: 'https://example.com/$id.mp4',
    thumbnailUrl: 'https://example.com/$id.jpg',
  );
}

class _EmptyTrends extends TrendingHashtags {
  @override
  Future<List<TrendingHashtag>> build() async => [];

  @override
  Future<void> refresh() async {}
}
