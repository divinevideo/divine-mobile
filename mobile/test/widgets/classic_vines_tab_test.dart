// ABOUTME: Widget tests for the Classics explore tab.
// ABOUTME: Covers the #6157 refresh guard and opening a tapped classic.
//
// The first test is the regression test for issue #6157:
// ClassicVinesTab._refreshClassics used `ref` after `await` gaps without a
// `mounted` guard. If the tab was disposed while a
// throttled-network refresh was still in flight, the resumed refresh called
// `ref.invalidate` on the unmounted widget and threw
// `Bad state: Using "ref" when a widget ... has been unmounted is unsafe`.
//
// This drives the REAL ClassicVinesTab: its empty/unavailable auto-refresh fires
// `_refreshClassics`, which is then held mid-`await` on a gated funnelcake future.
// The tree is disposed, then the future is completed so `_refreshClassics` resumes
// on a disposed widget. Without the guard this fails with the StateError above
// (flutter_test surfaces the unhandled async error); with the guard the refresh
// returns cleanly.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/config/adaptive_classics.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/classic_vines_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/feed_repository_provider.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/state/video_feed_state.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/classic_vines_tab.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/go_router.dart';
import '../helpers/scroll.dart';
import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';

// A funnelcake future the test controls, so it can dispose the widget while
// `_refreshClassics` is suspended on `await ref.read(funnelcakeAvailableProvider.future)`.
late Completer<bool> availabilityGate;
int funnelcakeBuildCount = 0;

class _ControlledFunnelcakeAvailable extends FunnelcakeAvailable {
  @override
  Future<bool> build() async {
    funnelcakeBuildCount++;
    // First build resolves false so ClassicVinesTab renders its unavailable
    // state, whose autoRefresh fires _refreshClassics. Once _refreshClassics
    // calls refresh() -> invalidateSelf, the next build stays pending on the
    // gate, holding the widget in the disposal-vulnerable await.
    if (funnelcakeBuildCount == 1) return false;
    return availabilityGate.future;
  }
}

class _EmptyClassicVinesFeed extends ClassicVinesFeed {
  @override
  Future<VideoFeedState> build() async =>
      const VideoFeedState(videos: [], hasMoreContent: false);
}

class _FilteredClassicVinesFeed extends ClassicVinesFeed {
  int refreshes = 0;

  @override
  Future<VideoFeedState> build() async => const VideoFeedState(
    videos: [],
    hiddenReasons: {FeedHiddenReason.camera},
    hasMoreContent: false,
  );

  @override
  Future<void> refresh() async => refreshes++;
}

class _MockFeedRepository extends Mock implements FeedRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _AvailableFunnelcake extends FunnelcakeAvailable {
  @override
  Future<bool> build() async => true;
}

class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];

  @override
  void log(String message) {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    recordedErrors.add(error);
  }
}

const _classicPubkey =
    '1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef';
const _firstClassicId =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _secondClassicId =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

VideoEvent _classic(String id) => VideoEvent(
  id: id,
  pubkey: _classicPubkey,
  createdAt: 1400000000,
  content: '',
  timestamp: DateTime.utc(2014, 5, 13),
  videoUrl: 'https://media.divine.video/$id.mp4',
  thumbnailUrl: 'https://media.divine.video/$id.jpg',
);

class _LoadedClassicVinesFeed extends ClassicVinesFeed {
  _LoadedClassicVinesFeed({this.warnFirst = false});

  final bool warnFirst;

  @override
  Future<VideoFeedState> build() async => VideoFeedState(
    videos: [
      _classic(_firstClassicId)
          .copyWith(warnLabels: warnFirst ? ['violence'] : []),
      _classic(_secondClassicId),
    ],
    hasMoreContent: false,
  );
}

Widget _host() => ProviderScope(
  overrides: [
    funnelcakeAvailableProvider.overrideWith(
      _ControlledFunnelcakeAvailable.new,
    ),
    classicVinesFeedProvider.overrideWith(_EmptyClassicVinesFeed.new),
  ],
  child: const MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: ClassicVinesTab()),
  ),
);

void main() {
  group(ClassicVinesTab, () {
    testWidgets('shows ranked Viners while the video feed is loading', (
      tester,
    ) async {
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            classicVinesAvailableProvider.overrideWith((ref) async => true),
            visibleClassicVinesFeedProvider.overrideWithValue(
              const AsyncLoading(),
            ),
            topClassicVinersProvider.overrideWith(
              (ref) async => const [
                ClassicViner(
                  pubkey: _classicPubkey,
                  authorName: 'Archive creator',
                  totalLoops: 100,
                  videoCount: 2,
                ),
              ],
            ),
            userProfileReactiveProvider.overrideWith(
              (ref, pubkey) => Stream.value(null),
            ),
          ],
          home: const Scaffold(body: ClassicVinesTab()),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Archive creator'), findsOneWidget);
      expect(find.byType(VideoThumbnailWidget), findsNothing);
    });

    testWidgets(
      'ClassicVinesTab does not throw when disposed mid-refresh (#6157)',
      (tester) async {
        availabilityGate = Completer<bool>();
        funnelcakeBuildCount = 0;

        await tester.pumpWidget(_host());
        // Resolve providers, render the unavailable state, then run the post-frame
        // autoRefresh -> _refreshClassics -> funnelcake refresh() -> await the
        // (now gated, pending) funnelcake future.
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 10));
        }

        // The refresh must actually be in flight: _refreshClassics invalidated
        // funnelcake, triggering a second (pending) build.
        expect(
          funnelcakeBuildCount,
          greaterThanOrEqualTo(2),
          reason: '_refreshClassics should have re-invalidated funnelcake',
        );

        // Dispose the tree while _refreshClassics is suspended on the future.
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SizedBox(),
          ),
        );

        // Completing the future resumes _refreshClassics after the widget is gone.
        // Without the mounted guard, ref.invalidate throws an unhandled StateError
        // that flutter_test surfaces as a test failure; with it, the refresh bails.
        availabilityGate.complete(false);
        await tester.pump(const Duration(milliseconds: 10));
        await tester.pump(const Duration(milliseconds: 10));

        expect(tester.takeException(), isNull);
      },
    );

    group('when filters hide every classic', () {
      testWidgets('pulling down asks the server again', (tester) async {
        final feed = _FilteredClassicVinesFeed();
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              classicVinesAvailableProvider.overrideWith((ref) async => true),
              classicVinesFeedProvider.overrideWith(() => feed),
            ],
            home: const Scaffold(body: ClassicVinesTab()),
          ),
        );
        await tester.pumpAndSettle();
        // The server already answered, so nothing asks again by itself.
        expect(feed.refreshes, 0);

        await tester.fling(
          find.byType(FilteredFeedNotice),
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();

        expect(feed.refreshes, 1);
      });
    });

    group('navigation', () {
      late _MockFeedRepository feedRepository;
      late MockGoRouter router;
      late CrashReporter originalReporter;
      late _RecordingCrashReporter reporter;
      late LogCaptureService logCapture;

      // Thumbnails resolve through the process-global image cache; stub it so
      // no real cache-manager work or cleanup timer runs (#5158 seam).
      setUp(() async {
        debugImageCacheOverride = createMockMediaCacheManager();
        feedRepository = _MockFeedRepository();
        router = MockGoRouter();
        originalReporter = detachedFailureReporter;
        reporter = _RecordingCrashReporter();
        detachedFailureReporter = reporter;
        logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
      });
      tearDown(() async {
        debugImageCacheOverride = null;
        detachedFailureReporter = originalReporter;
        await logCapture.clearAllLogs();
      });

      Future<void> pumpLoadedTab(
        WidgetTester tester, {
        bool warnFirst = false,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              classicVinesAvailableProvider.overrideWith((ref) async => true),
              classicVinesFeedProvider.overrideWith(
                () => _LoadedClassicVinesFeed(warnFirst: warnFirst),
              ),
              feedRepositoryProvider.overrideWithValue(feedRepository),
            ],
            home: MockGoRouterProvider(
              goRouter: router,
              child: const Scaffold(body: ClassicVinesTab()),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets(
        'shows both Classics thumbnails when one video carries a warning',
        (tester) async {
          await pumpLoadedTab(tester, warnFirst: true);
          expect(find.byType(VideoThumbnailWidget), findsNWidgets(2));
        },
      );

      testWidgets('opens the tapped classic in the fullscreen feed', (
        tester,
      ) async {
        when(
          () => router.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});

        await pumpLoadedTab(tester);
        final secondTile = find.byType(VideoThumbnailWidget).at(1);
        await scrollUntilTappable(
          tester,
          secondTile,
          100,
          scrollable: find
              .descendant(
                of: find.byType(CustomScrollView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final secondTileRect = tester.getRect(
          find.ancestor(
            of: secondTile,
            matching: find.byType(VideoTileThumbnailBoundary),
          ),
        );
        await tester.tap(secondTile);
        await tester.pump();

        final args =
            verify(
                  () => router.push<void>(
                    '/pooled-video-feed?video=$_secondClassicId',
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as PooledFullscreenVideoFeedArgs;
        expect(args.source, isA<ClassicVinesViewSource>());
        expect(args.feedRepository, same(feedRepository));
        expect(args.initialIndex, 0);
        expect(
          (args.source as ClassicVinesViewSource).anchor?.id,
          _secondClassicId,
        );
        expect(args.initialVideoId, _secondClassicId);
        expect(args.tileOrigin?.videoId, _secondClassicId);
        expect(args.tileOrigin?.rect, secondTileRect);
        expect(
          args.contextTitle,
          lookupAppLocalizations(const Locale('en')).exploreTabClassics,
        );
        expect(args.trafficSource, ViewTrafficSource.discoveryClassic);
      });

      testWidgets('copies the remaining archive clips into the player route', (
        tester,
      ) async {
        when(
          () => router.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});
        await pumpLoadedTab(tester);
        await tester.tap(find.byType(VideoThumbnailWidget).first);
        await tester.pump();

        final args =
            verify(
                  () => router.push<void>(
                    '/pooled-video-feed?video=$_firstClassicId',
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as PooledFullscreenVideoFeedArgs;
        final source = args.source as ClassicVinesViewSource;
        expect(source.anchor?.id, _firstClassicId);
        expect(source.archiveSeed.map((video) => video.id), [_secondClassicId]);
      });

      testWidgets('a failed fullscreen push is observed, not left unhandled', (
        tester,
      ) async {
        when(
          () => router.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) => Future<void>.error(StateError('route failed')));

        await pumpLoadedTab(tester);
        await tester.tap(find.byType(VideoThumbnailWidget).first);
        await tester.pump();

        verify(
          () => router.push<void>(
            '/pooled-video-feed?video=$_firstClassicId',
            extra: any(named: 'extra'),
          ),
        ).called(1);
        expect(tester.takeException(), isNull);

        final logs = logCapture
            .getRecentLogs()
            .where((entry) => entry.name == 'ClassicVinesTab')
            .where((entry) => entry.level == LogLevel.error);
        expect(logs, hasLength(1));
        expect(logs.single.category, LogCategory.video);
        expect(
          logs.single.message,
          'Failed to open classic video: Bad state: route failed',
        );
        expect(
          reporter.recordedErrors.single,
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        );
      });

      testWidgets(
        'emits feed_first_content_visible when non-empty videos load and skips '
        'it when empty',
        (tester) async {
          final events = <(String, Map<String, Object>)>[];
          final tracker = FeedPerformanceTracker(
            sink: _RecordingFeedSink(events),
          );
          final loadedCompleter = Completer<VideoFeedState>();

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                feedPerformanceTrackerProvider.overrideWithValue(tracker),
                classicVinesAvailableProvider.overrideWith((ref) async => true),
                classicVinesFeedProvider.overrideWith(
                  () => _PagedClassicVinesFeed([loadedCompleter]),
                ),
                feedRepositoryProvider.overrideWithValue(feedRepository),
              ],
              home: MockGoRouterProvider(
                goRouter: router,
                child: const Scaffold(body: ClassicVinesTab()),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          loadedCompleter.complete(
            VideoFeedState(
              videos: [_classic(_firstClassicId), _classic(_secondClassicId)],
              hasMoreContent: false,
            ),
          );
          await tester.pumpAndSettle();

          final fcvEvents = events
              .where((e) => e.$1 == 'feed_first_content_visible')
              .toList();
          expect(fcvEvents, hasLength(1));
          expect(fcvEvents.single.$2['feed_type'], 'classics');
          expect(fcvEvents.single.$2['video_count'], 2);

          // Unmount before verifying empty feed does not emit FCV.
          await tester.pumpWidget(const SizedBox.shrink());
          events.clear();

          final emptyCompleter = Completer<VideoFeedState>();
          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                feedPerformanceTrackerProvider.overrideWithValue(tracker),
                classicVinesAvailableProvider.overrideWith((ref) async => true),
                classicVinesFeedProvider.overrideWith(
                  () => _PagedClassicVinesFeed([emptyCompleter]),
                ),
                feedRepositoryProvider.overrideWithValue(feedRepository),
              ],
              home: MockGoRouterProvider(
                goRouter: router,
                child: const Scaffold(body: ClassicVinesTab()),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          emptyCompleter.complete(
            VideoFeedState(
              videos: const [],
              hasMoreContent: false,
              lastUpdated: DateTime(2026),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            events.where((e) => e.$1 == 'feed_first_content_visible'),
            isEmpty,
          );
        },
      );
    });

    group('load telemetry', () {
      const failedPage = VideoFeedState(
        videos: [],
        hasMoreContent: false,
        error:
            'FunnelcakeTimeoutException: Request timed out for '
            'https://api.divine.video/api/v2/videos/classics/recommendations',
      );
      late List<(String, Map<String, Object>)> events;
      late List<Completer<VideoFeedState>> pages;

      setUp(() => events = []);

      List<String> eventNames() => [for (final event in events) event.$1];

      Future<void> pumpTab(WidgetTester tester) async {
        // Made here so they complete on the test's fake clock.
        pages = [Completer(), Completer()];
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              feedPerformanceTrackerProvider.overrideWithValue(
                FeedPerformanceTracker(sink: _RecordingFeedSink(events)),
              ),
              adaptiveClassicsEnabledProvider.overrideWithValue(true),
              classicVinesAvailableProvider.overrideWith((ref) async => true),
              classicVinesFeedProvider.overrideWith(
                () => _PagedClassicVinesFeed(pages),
              ),
              feedRepositoryProvider.overrideWithValue(_MockFeedRepository()),
            ],
            home: const Scaffold(body: ClassicVinesTab()),
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      Future<void> reload(WidgetTester tester) async {
        ProviderScope.containerOf(
          tester.element(find.byType(ClassicVinesTab)),
        ).read(_reloads.notifier).state++;
        await tester.pump();
      }

      testWidgets('reports a failed first page as an error', (tester) async {
        await pumpTab(tester);

        pages.first.complete(failedPage);
        await tester.pumpAndSettle();

        expect(eventNames(), ['feed_load_started', 'feed_error']);
      });

      testWidgets('keeps the request URL out of the reported error', (
        tester,
      ) async {
        await pumpTab(tester);

        pages.first.complete(failedPage);
        await tester.pumpAndSettle();

        final error = events.singleWhere((event) => event.$1 == 'feed_error');
        expect(error.$2['error_message'], isNot(contains('https://')));
      });

      testWidgets('finishes a reload after a failure when its videos arrive', (
        tester,
      ) async {
        await pumpTab(tester);
        pages.first.complete(failedPage);
        await tester.pumpAndSettle();
        events.clear();

        await reload(tester);
        expect(eventNames(), ['feed_load_started']);

        pages.last.complete(
          VideoFeedState(
            videos: [_classic(_firstClassicId)],
            hasMoreContent: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(eventNames(), [
          'feed_load_started',
          'feed_first_batch_received',
          'feed_first_content_visible',
          'feed_load_complete',
        ]);
      });

      testWidgets('does not count a reload behind videos already shown', (
        tester,
      ) async {
        await pumpTab(tester);
        pages.first.complete(
          VideoFeedState(
            videos: [_classic(_firstClassicId)],
            hasMoreContent: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(eventNames(), contains('feed_first_content_visible'));
        events.clear();

        await reload(tester);
        pages.last.complete(
          VideoFeedState(
            videos: [_classic(_secondClassicId)],
            hasMoreContent: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(events, isEmpty);
      });

      testWidgets('counts a reload that hides a personalized window', (
        tester,
      ) async {
        await pumpTab(tester);
        pages.first.complete(
          VideoFeedState(
            videos: [_classic(_firstClassicId)],
            hasMoreContent: false,
            containsRecommendations: true,
          ),
        );
        await tester.pumpAndSettle();
        events.clear();

        await reload(tester);
        expect(eventNames(), ['feed_load_started']);

        pages.last.complete(
          VideoFeedState(
            videos: [_classic(_secondClassicId)],
            hasMoreContent: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(eventNames(), contains('feed_first_content_visible'));
      });

      testWidgets('reports a failed reload that takes the videos away', (
        tester,
      ) async {
        await pumpTab(tester);
        pages.first.complete(
          VideoFeedState(
            videos: [_classic(_firstClassicId)],
            hasMoreContent: false,
          ),
        );
        await tester.pumpAndSettle();
        events.clear();

        await reload(tester);
        pages.last.complete(failedPage);
        await tester.pumpAndSettle();

        expect(eventNames(), ['feed_error']);
      });

      testWidgets('reports an empty feed once per load', (tester) async {
        await pumpTab(tester);
        pages.first.complete(
          VideoFeedState(
            videos: const [],
            hasMoreContent: false,
            lastUpdated: DateTime(2026),
          ),
        );
        await tester.pumpAndSettle();

        tester.element(find.byType(ClassicVinesTab)).markNeedsBuild();
        await tester.pump();

        expect(
          eventNames().where((name) => name == 'feed_empty'),
          hasLength(1),
        );
      });
    });

    group('load telemetry with the real feed', () {
      late List<(String, Map<String, Object>)> events;
      late List<Completer<HomeFeedResult>> requests;

      List<String> eventNames() => [for (final event in events) event.$1];

      Future<ProviderContainer> pumpTab(WidgetTester tester) async {
        events = [];
        requests = [];
        final repository = _MockVideosRepository();
        stubVideoVisibility(repository);
        when(
          () => repository.getClassicVideos(
            limit: any(named: 'limit'),
            cursor: any(named: 'cursor'),
            skipCache: any(named: 'skipCache'),
            archiveOnly: any(named: 'archiveOnly'),
          ),
        ).thenAnswer((_) {
          final request = Completer<HomeFeedResult>();
          requests.add(request);
          return request.future;
        });
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              feedPerformanceTrackerProvider.overrideWithValue(
                FeedPerformanceTracker(sink: _RecordingFeedSink(events)),
              ),
              appReadyProvider.overrideWith((ref) => ref.watch(_appReady)),
              adaptiveClassicsEnabledProvider.overrideWithValue(false),
              classicVinesAvailableProvider.overrideWith((ref) async => true),
              funnelcakeAvailableProvider.overrideWith(
                _AvailableFunnelcake.new,
              ),
              videosRepositoryProvider.overrideWithValue(repository),
              feedRepositoryProvider.overrideWithValue(_MockFeedRepository()),
            ],
            home: const Scaffold(body: ClassicVinesTab()),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(requests, isNotEmpty);
        expect(eventNames(), ['feed_load_started']);
        return ProviderScope.containerOf(
          tester.element(find.byType(ClassicVinesTab)),
        );
      }

      testWidgets('drops a load that the app going inactive cuts short', (
        tester,
      ) async {
        final container = await pumpTab(tester);

        container.read(_appReady.notifier).state = false;
        await tester.pump();
        await tester.pump();

        expect(eventNames(), ['feed_load_started']);
      });

      testWidgets('drops a load that a refresh replaces', (tester) async {
        final container = await pumpTab(tester);
        final replaced = requests.last;

        unawaited(container.read(classicVinesFeedProvider.notifier).refresh());
        await tester.pump();
        expect(requests.last, isNot(same(replaced)));
        replaced.complete(HomeFeedResult(videos: [_classic(_firstClassicId)]));
        await tester.pump();
        await tester.pump();

        expect(eventNames(), ['feed_load_started']);
      });
    });
  });
}

/// Bumping this reloads [_PagedClassicVinesFeed] the way a changed dependency
/// does.
final _reloads = StateProvider<int>((ref) => 0);

final _appReady = StateProvider<bool>((ref) => true);

/// Answers each build with the next of the given pages.
class _PagedClassicVinesFeed extends ClassicVinesFeed {
  _PagedClassicVinesFeed(this._pages);

  final List<Completer<VideoFeedState>> _pages;
  int _builds = 0;

  @override
  Future<VideoFeedState> build() {
    ref.watch(_reloads);
    return _pages[_builds++].future;
  }

  // The empty state asks for a refresh by itself.
  @override
  Future<void> refresh() async {}
}

class _RecordingFeedSink implements AnalyticsEventSink {
  _RecordingFeedSink(this.events);

  final List<(String, Map<String, Object>)> events;

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    events.add((name, Map<String, Object>.from(parameters)));
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
    Map<String, Object>? parameters,
  }) async {}

  @override
  Future<void> setUserId(String? userId) async {}
}
