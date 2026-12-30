// Pins the For You header's accessibility contract (#6852): the header strip
// is a single labelled button rather than a silent tap region wrapped around a
// second labelled button, and activating it opens the algorithm explainer.

import 'dart:async';

import 'package:analytics/analytics.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/for_you_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/state/video_feed_state.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:openvine/widgets/for_you_tab.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_provider_overrides.dart';

class _AvailableFunnelcake extends FunnelcakeAvailable {
  @override
  Future<bool> build() async => true;
}

class _EmptyForYouFeed extends ForYouFeed {
  @override
  Future<VideoFeedState> build() async =>
      const VideoFeedState(videos: [], hasMoreContent: false);
}

class _OneVideoForYouFeed extends ForYouFeed {
  @override
  Future<VideoFeedState> build() async =>
      VideoFeedState(videos: [_video('route-video')], hasMoreContent: false);
}

class _FilteredForYouFeed extends ForYouFeed {
  _FilteredForYouFeed({required this.hasMore});

  final bool hasMore;
  final requests = <String>[];
  bool fails = false;

  @override
  Future<VideoFeedState> build() async => VideoFeedState(
    videos: const [],
    hiddenReasons: const {FeedHiddenReason.camera},
    hasMoreContent: hasMore,
  );

  @override
  Future<void> loadMore() async {
    requests.add('next page');
    if (fails) {
      state = AsyncData(state.requireValue.copyWith(error: 'offline'));
    }
  }

  @override
  Future<void> refresh() async => requests.add('first page');
}

VideoEvent _video(String id) => VideoEvent(
  id: id,
  pubkey: 'test-pubkey',
  createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
  content: 'Test video',
  timestamp: DateTime(2026),
  videoUrl: 'https://example.com/$id.mp4',
  thumbnailUrl: 'https://example.com/$id.jpg',
);

Widget _host({
  double textScale = 1,
  ForYouFeed Function() feed = _EmptyForYouFeed.new,
}) => ProviderScope(
  overrides: [
    funnelcakeAvailableProvider.overrideWith(_AvailableFunnelcake.new),
    forYouFeedProvider.overrideWith(feed),
    // ForYouTab hosts a ComposableVideoGrid, which resolves the viewer's
    // pubkey through the auth service to decide per-video ownership.
    sharedPreferencesProvider.overrideWithValue(createMockSharedPreferences()),
    authServiceProvider.overrideWithValue(createMockAuthService()),
    nostrServiceProvider.overrideWithValue(createMockNostrService()),
  ],
  child: MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: const Scaffold(body: ForYouTab()),
      ),
    ),
  ),
);

/// Narrowest screen the app targets, where the header has the least room.
const _narrowWidth = 320.0;

void _useNarrowScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(_narrowWidth, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(ForYouTab, () {
    testWidgets('header is one button named by its visible title', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await tester.pumpWidget(_host());
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(find.text(l10n.forYouAlgorithmTitle)),
        isSemantics(
          isButton: true,
          label: l10n.forYouAlgorithmTitle,
          hint: l10n.forYouAlgorithmHowItWorksTitle,
        ),
      );

      // The info icon opens the same sheet as the row, so it contributes no
      // node of its own — walking up from it lands on the header's button
      // rather than a second one announcing the same action.
      expect(
        tester.getSemantics(find.byType(DivineIconButton)),
        isSemantics(label: l10n.forYouAlgorithmTitle),
      );

      handle.dispose();
    });

    testWidgets('tapping the header opens the algorithm explainer', (
      tester,
    ) async {
      await tester.pumpWidget(_host());
      await tester.pumpAndSettle();

      // The subtitle renders only inside the explainer sheet, so it proves the
      // sheet opened instead of matching something in the header strip.
      expect(find.text(l10n.forYouAlgorithmSubtitle), findsNothing);

      await tester.tap(find.text(l10n.forYouAlgorithmTitle));
      await tester.pumpAndSettle();

      expect(find.text(l10n.forYouAlgorithmSubtitle), findsOneWidget);
    });

    group('when filters hide every video', () {
      Future<_FilteredForYouFeed> pumpTab(
        WidgetTester tester, {
        required bool hasMore,
      }) async {
        final feed = _FilteredForYouFeed(hasMore: hasMore);
        await tester.pumpWidget(_host(feed: () => feed));
        await tester.pumpAndSettle();
        expect(find.byType(FilteredFeedNotice), findsOneWidget);
        // The tab refreshes once while it waits for the availability check.
        feed.requests.clear();
        return feed;
      }

      testWidgets('Retry moves on to the next page', (tester) async {
        final feed = await pumpTab(tester, hasMore: true);

        await tester.tap(find.text(l10n.feedRetry));
        await tester.pumpAndSettle();

        expect(feed.requests, ['next page']);
      });

      testWidgets('Retry starts over after the last page', (tester) async {
        final feed = await pumpTab(tester, hasMore: false);

        await tester.tap(find.text(l10n.feedRetry));
        await tester.pumpAndSettle();

        expect(feed.requests, ['first page']);
      });

      testWidgets('a failed Retry says so', (tester) async {
        final feed = await pumpTab(tester, hasMore: true);
        feed.fails = true;

        await tester.tap(find.text(l10n.feedRetry));
        await tester.pumpAndSettle();

        expect(find.text(l10n.forYouErrorTitle), findsOneWidget);
        expect(find.text(l10n.forYouEmptyTitle), findsNothing);
      });

      testWidgets('pulling down starts over', (tester) async {
        final feed = await pumpTab(tester, hasMore: false);

        await tester.fling(
          find.byType(FilteredFeedNotice),
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();

        expect(feed.requests, ['first page']);
      });
    });

    testWidgets('tapping a video opens its fullscreen route', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: ForYouTab()),
          ),
          GoRoute(
            path: PooledFullscreenVideoFeedScreen.path,
            builder: (context, state) => Scaffold(
              body: Text(
                'opened video '
                '${state.uri.queryParameters[PooledFullscreenVideoFeedScreen.videoQueryParameter]}',
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            funnelcakeAvailableProvider.overrideWith(_AvailableFunnelcake.new),
            forYouFeedProvider.overrideWith(_OneVideoForYouFeed.new),
            sharedPreferencesProvider.overrideWithValue(
              createMockSharedPreferences(),
            ),
            authServiceProvider.overrideWithValue(createMockAuthService()),
            nostrServiceProvider.overrideWithValue(createMockNostrService()),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // The grid stays empty here, so the tap comes from the grid's callback.
      var originRead = false;
      tester
          .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
          .onVideoTap([_video('route-video')], 0, () {
            originRead = true;
            return null;
          });
      await tester.pumpAndSettle();

      expect(find.text('opened video route-video'), findsOneWidget);
      // The player is asked to grow out of the tapped tile.
      expect(originRead, isTrue);
      router.dispose();
    });

    // The largest scale is deliberate: at the default scale the title's
    // measured width depends on which font resolves in the test environment,
    // so that case would report on font loading rather than on layout.
    // Asserting geometry rather than a caught overflow exception keeps this
    // independent of the debug-only overflow reporter.
    testWidgets('header keeps the info button on screen at the largest text '
        'scale', (tester) async {
      _useNarrowScreen(tester);

      await tester.pumpWidget(_host(textScale: 3));
      await tester.pumpAndSettle();

      expect(
        tester.getRect(find.byType(DivineIconButton)).right,
        lessThanOrEqualTo(_narrowWidth),
      );
    });

    testWidgets(
      'emits feed_first_content_visible via default feedPerformanceTrackerProvider '
      'when non-empty videos load',
      (tester) async {
        final events = <(String, Map<String, Object>)>[];
        final tracker = FeedPerformanceTracker(
          sink: _RecordingForYouSink(events),
        );
        final completer = Completer<VideoFeedState>();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...getStandardTestOverrides(),
              feedPerformanceTrackerProvider.overrideWithValue(tracker),
              forYouAvailableProvider.overrideWithValue(true),
              forYouFeedProvider.overrideWith(
                () => _CompleterForYouFeed(completer),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: ForYouTab()),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        completer.complete(
          VideoFeedState(
            videos: [_video('for-you-1'), _video('for-you-2')],
            hasMoreContent: false,
          ),
        );
        await tester.pumpAndSettle();

        final fcvEvents = events
            .where((e) => e.$1 == 'feed_first_content_visible')
            .toList();
        expect(fcvEvents, hasLength(1));
        expect(fcvEvents.single.$2['feed_type'], 'for_you');
        expect(fcvEvents.single.$2['video_count'], 2);
      },
    );
  });
}

class _CompleterForYouFeed extends ForYouFeed {
  _CompleterForYouFeed(this._completer);

  final Completer<VideoFeedState> _completer;

  @override
  Future<VideoFeedState> build() => _completer.future;
}

class _RecordingForYouSink implements AnalyticsEventSink {
  _RecordingForYouSink(this.events);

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
