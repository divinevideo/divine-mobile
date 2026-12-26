// ABOUTME: Unit tests for ExploreTabsCubit availability + tab ordering logic.

import 'package:analytics/analytics.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/explore_tabs/explore_tabs_cubit.dart';
import 'package:openvine/services/top_hashtags_service.dart';

import '../../helpers/screen_load_recorder.dart';

class _MockTopHashtagsLoader extends Mock implements TopHashtagsLoader {}

class _RecordingAnalyticsSink implements AnalyticsEventSink {
  final events = <({String name, Map<String, Object> parameters})>[];

  @override
  Future<void> setUserId(String? userId) async {}

  @override
  Future<void> logEvent({
    required String name,
    required Map<String, Object> parameters,
  }) async {
    events.add((name: name, parameters: parameters));
  }

  @override
  Future<void> logScreenView({
    required String screenName,
    String? screenClass,
    Map<String, Object>? parameters,
  }) async {}
}

/// A cubit whose analytics writes go nowhere, for the tab-ordering tests.
ExploreTabsCubit _buildCubit() => ExploreTabsCubit(
  screenAnalytics: ScreenAnalyticsService(
    history: PageLoadHistory(),
    sink: const NoOpAnalyticsEventSink(),
  ),
);

void main() {
  group(ExploreTabsCubit, () {
    test('initial state has only the base tabs', () {
      final cubit = _buildCubit();
      addTearDown(cubit.close);

      expect(cubit.state.classicsAvailable, isFalse);
      expect(cubit.state.forYouAvailable, isFalse);
      expect(cubit.state.appsAvailable, isFalse);
      expect(cubit.state.newCreatorsAvailable, isFalse);
      expect(cubit.state.tabNames, const [
        'latest',
        'popular',
        'categories',
        'lists',
        'badges',
      ]);
      expect(cubit.state.tabCount, 5);
    });

    blocTest<ExploreTabsCubit, ExploreTabsState>(
      'emits new tab order when availability changes',
      build: _buildCubit,
      act: (cubit) => cubit.updateAvailability(
        classicsAvailable: true,
        newCreatorsAvailable: true,
        forYouAvailable: true,
        appsAvailable: true,
      ),
      expect: () => [
        isA<ExploreTabsState>().having((s) => s.tabCount, 'tabCount', 9).having(
          (s) => s.tabNames,
          'tabNames',
          const [
            'classics',
            'latest',
            'new',
            'popular',
            'categories',
            'for_you',
            'lists',
            'badges',
            'apps',
          ],
        ),
      ],
    );

    blocTest<ExploreTabsCubit, ExploreTabsState>(
      'adds Series right after Lists when series are available',
      build: _buildCubit,
      act: (cubit) => cubit.updateAvailability(
        classicsAvailable: false,
        newCreatorsAvailable: false,
        forYouAvailable: false,
        appsAvailable: false,
        seriesAvailable: true,
      ),
      expect: () => [
        isA<ExploreTabsState>()
            .having((s) => s.seriesAvailable, 'seriesAvailable', isTrue)
            .having((s) => s.tabNames, 'tabNames', const [
              'latest',
              'popular',
              'categories',
              'lists',
              exploreSeriesTabName,
              'badges',
            ]),
      ],
    );

    blocTest<ExploreTabsCubit, ExploreTabsState>(
      'does not emit when availability is unchanged',
      build: _buildCubit,
      act: (cubit) => cubit.updateAvailability(
        classicsAvailable: false,
        newCreatorsAvailable: false,
        forYouAvailable: false,
        appsAvailable: false,
      ),
      expect: () => const <ExploreTabsState>[],
    );

    group('index <-> name conversion', () {
      test('shifts indices when an earlier optional tab appears', () {
        const withoutClassics = ExploreTabsState();
        expect(withoutClassics.indexForName('popular'), 1);
        expect(withoutClassics.indexForName(exploreLatestTabName), 0);
        expect(withoutClassics.indexForName(explorePopularTabName), 1);

        const withClassics = ExploreTabsState(classicsAvailable: true);
        expect(withClassics.indexForName('classics'), 0);
        expect(withClassics.indexForName('popular'), 2);
        expect(withClassics.indexForName(exploreLatestTabName), 1);
        expect(withClassics.indexForName(explorePopularTabName), 2);
      });

      test('places New right after Latest only when it is available', () {
        const withoutNew = ExploreTabsState();
        expect(withoutNew.tabNames, isNot(contains(exploreNewTabName)));
        expect(withoutNew.indexForName(exploreLatestTabName), 0);

        const withNew = ExploreTabsState(newCreatorsAvailable: true);
        expect(withNew.indexForName(exploreLatestTabName), 0);
        expect(withNew.indexForName(exploreNewTabName), 1);
        expect(withNew.indexForName(explorePopularTabName), 2);
      });

      test('defaults to the Latest tab', () {
        const state = ExploreTabsState(newCreatorsAvailable: true);
        expect(exploreDefaultTabName, exploreLatestTabName);
        expect(
          state.nameForIndex(state.indexForName(exploreDefaultTabName)),
          exploreLatestTabName,
        );
      });

      blocTest<ExploreTabsCubit, ExploreTabsState>(
        'emits when only New availability changes',
        build: _buildCubit,
        act: (cubit) => cubit.updateAvailability(
          classicsAvailable: false,
          newCreatorsAvailable: true,
          forYouAvailable: false,
          appsAvailable: false,
        ),
        expect: () => [
          isA<ExploreTabsState>().having(
            (s) => s.tabNames.take(2),
            'first tabs',
            const ['latest', 'new'],
          ),
        ],
      );

      test('nameForIndex round-trips with indexForName', () {
        const state = ExploreTabsState(
          classicsAvailable: true,
          forYouAvailable: true,
          appsAvailable: true,
        );
        for (final name in state.tabNames) {
          expect(state.nameForIndex(state.indexForName(name)), name);
        }
      });

      test('unknown name falls back to the default tab index', () {
        const state = ExploreTabsState();
        expect(
          state.indexForName('does-not-exist'),
          state.indexForName(exploreDefaultTabName),
        );
      });

      test('out-of-range index falls back to popular', () {
        const state = ExploreTabsState();
        expect(state.nameForIndex(999), 'popular');
        expect(state.nameForIndex(-1), 'popular');
      });
    });

    group('side effects', () {
      late _RecordingAnalyticsSink analyticsSink;
      late ScreenAnalyticsService analytics;
      late _MockTopHashtagsLoader topHashtags;
      late ExploreTabsCubit cubit;

      setUp(() {
        analyticsSink = _RecordingAnalyticsSink();
        analytics = ScreenAnalyticsService(
          history: PageLoadHistory(),
          sink: analyticsSink,
        );
        topHashtags = _MockTopHashtagsLoader();
        cubit = ExploreTabsCubit(
          screenAnalytics: analytics,
          topHashtags: topHashtags,
        );
      });

      tearDown(() async {
        await cubit.close();
      });

      test('trackScreenLoad starts the explore screen analytics session', () {
        expect(analytics.activeSessionCount, 0);

        cubit.trackScreenLoad();

        expect(analytics.activeSessionCount, 1);
      });

      test('trackTabChange records the selected explore tab', () async {
        cubit.trackTabChange('popular');

        await pumpEventQueue();

        expect(analyticsSink.events, hasLength(1));
        expect(analyticsSink.events.single.name, 'tab_changed');
        expect(
          analyticsSink.events.single.parameters,
          containsPair('screen_name', 'explore_screen'),
        );
        expect(
          analyticsSink.events.single.parameters,
          containsPair('tab_name', 'popular'),
        );
      });

      test('loadHashtags delegates to the injected hashtag loader', () async {
        when(() => topHashtags.loadTopHashtags()).thenAnswer((_) async {});

        await cubit.loadHashtags();

        verify(() => topHashtags.loadTopHashtags()).called(1);
      });
    });

    group('load telemetry', () {
      late ScreenLoadRecorder recorder;
      late ExploreTabsCubit cubit;

      setUp(() {
        recorder = ScreenLoadRecorder();
        cubit = ExploreTabsCubit(
          screenAnalytics: ScreenAnalyticsService(
            history: PageLoadHistory(),
            sink: const NoOpAnalyticsEventSink(),
          ),
          loadTelemetry: recorder.telemetry(AnalyticsSurface.explore),
        );
        addTearDown(cubit.close);
      });

      test('completes when the tab Explore opened on shows its grid', () async {
        cubit
          ..trackScreenLoad(initialTabName: exploreDefaultTabName)
          ..reportFeedTabShown(
            exploreDefaultTabName,
            itemCount: 30,
            hasMore: true,
          );
        await pumpEventQueue();

        expect(recorder.results, [SurfaceLoadResult.success]);
        expect(
          recorder.loads.single,
          allOf(
            containsPair(AnalyticsParam.tab, exploreDefaultTabName),
            containsPair(AnalyticsParam.itemCount, 30),
          ),
        );
      });

      test('reports empty for a tab with no videos', () async {
        cubit
          ..trackScreenLoad(initialTabName: explorePopularTabName)
          ..reportFeedTabShown(explorePopularTabName, itemCount: 0);
        await pumpEventQueue();

        expect(recorder.results, [SurfaceLoadResult.empty]);
      });

      test('reports failure when the tab shows its error', () async {
        cubit
          ..trackScreenLoad(initialTabName: exploreDefaultTabName)
          ..reportFeedTabFailed(exploreDefaultTabName);
        await pumpEventQueue();

        expect(recorder.results, [SurfaceLoadResult.failure]);
      });

      test('reports dismissed when the user leaves the tab first, and ignores '
          'the tab they moved to', () async {
        cubit
          ..trackScreenLoad(initialTabName: exploreDefaultTabName)
          ..trackTabChange(explorePopularTabName)
          ..reportFeedTabShown(explorePopularTabName, itemCount: 12);
        await pumpEventQueue();

        expect(recorder.results, [SurfaceLoadResult.dismissed]);
      });

      test('reports dismissed when closed before the grid showed', () async {
        cubit.trackScreenLoad(initialTabName: exploreDefaultTabName);
        await cubit.close();
        await pumpEventQueue();

        expect(recorder.results, [SurfaceLoadResult.dismissed]);
      });

      test('does not time a tab that reports no grid', () async {
        cubit
          ..trackScreenLoad(initialTabName: exploreClassicsTabName)
          ..reportFeedTabShown(exploreDefaultTabName, itemCount: 30);
        await cubit.close();
        await pumpEventQueue();

        expect(recorder.loads, isEmpty);
      });
    });
  });
}
