// ABOUTME: Tests for Explore's Series tab view: loading, empty and error
// ABOUTME: states, series rows with watched and next episodes, and taps.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_cubit.dart';
import 'package:openvine/features/series_discovery/view/series_discovery_row.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/screens/explore/tabs/explore_series_tab.dart';
import 'package:openvine/services/seen_videos_service.dart';

import '../../../helpers/go_router.dart';
import '../../../helpers/scroll.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockSeriesDiscoveryCubit extends MockCubit<SeriesDiscoveryState>
    implements SeriesDiscoveryCubit {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockSeenVideosService extends Mock implements SeenVideosService {}

final String _author = testPubkeyFromSeed(3);
final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

DiscoveredSeries _series({bool complete = false}) {
  final summary = DiscoveredSeries(
    list: CuratedList(
      id: 'night-markets',
      name: 'Night markets',
      description: 'Six nights, six markets.',
      pubkey: _author,
      videoEventIds: const [],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
    episodeCount: 3,
    episodes: const [
      DiscoveredSeriesEpisode(number: 1, videoId: 'e1', title: 'Market one'),
      DiscoveredSeriesEpisode(number: 2, videoId: 'e2', title: 'Market two'),
      DiscoveredSeriesEpisode(number: 3, videoId: 'e3'),
    ],
  );
  if (!complete) return summary;
  return summary.completedWith(
    summary.list.copyWith(
      videoEventIds: [
        'guest',
        for (var n = 1; n <= 3; n++) '34236:$_author:episode-$n',
      ],
    ),
  );
}

void main() {
  group(ExploreSeriesView, () {
    late _MockSeriesDiscoveryCubit cubit;
    late MockGoRouter goRouter;

    setUp(() {
      cubit = _MockSeriesDiscoveryCubit();
      goRouter = MockGoRouter();
      when(cubit.load).thenAnswer((_) async {});
      when(cubit.loadMore).thenAnswer((_) async {});
      when(cubit.retryLoadMore).thenAnswer((_) async {});
      when(
        () => goRouter.push<void>(any(), extra: any(named: 'extra')),
      ).thenAnswer((_) async {});
    });

    void givenState(SeriesDiscoveryState state) {
      when(() => cubit.state).thenReturn(state);
    }

    Widget buildView() => testMaterialApp(
      theme: VineTheme.theme,
      additionalOverrides: [
        userProfileReactiveProvider.overrideWith(
          (ref, pubkey) => Stream.value(null),
        ),
      ],
      home: MockGoRouterProvider(
        goRouter: goRouter,
        child: Scaffold(
          body: BlocProvider<SeriesDiscoveryCubit>.value(
            value: cubit,
            child: const ExploreSeriesView(),
          ),
        ),
      ),
    );

    group('renders', () {
      testWidgets('placeholder rows while the first page loads', (
        tester,
      ) async {
        givenState(
          const SeriesDiscoveryState(status: SeriesDiscoveryStatus.loading),
        );
        await tester.pumpWidget(buildView());

        expect(find.byType(SeriesDiscoveryRowsSkeleton), findsOneWidget);
        expect(find.byType(SeriesDiscoveryRow), findsNothing);
      });

      testWidgets('the empty state when no series exists', (tester) async {
        givenState(
          const SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [[]],
          ),
        );
        await tester.pumpWidget(buildView());

        expect(find.text(_l10n.seriesDiscoveryEmptyTitle), findsOneWidget);
        expect(find.text(_l10n.seriesDiscoveryEmptyBody), findsOneWidget);
        expect(find.text(_l10n.seriesDiscoveryRetry), findsNothing);
      });

      testWidgets('asks for the next page when the first one is empty', (
        tester,
      ) async {
        givenState(
          const SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [[]],
            nextCursor: 'c1',
          ),
        );
        await tester.pumpWidget(buildView());
        await tester.pump();

        expect(find.text(_l10n.seriesDiscoveryEmptyTitle), findsNothing);
        verify(cubit.loadMore).called(1);
      });

      testWidgets('a series row with its episodes and what was watched', (
        tester,
      ) async {
        givenState(
          SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [
              [_series()],
            ],
            watchedVideoIds: const {'e1'},
          ),
        );
        await tester.pumpWidget(buildView());

        expect(find.text('Night markets'), findsOneWidget);
        expect(find.text('Six nights, six markets.'), findsOneWidget);
        expect(find.text('Market one'), findsOneWidget);
        expect(find.text(_l10n.videoSeriesEpisodeBadge('2')), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            _l10n.seriesDiscoveryEpisodeWithTitle(
              _l10n.seriesStripEpisodeWatched('1'),
              'Market one',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            _l10n.seriesDiscoveryEpisodeWithTitle(
              _l10n.seriesDiscoveryEpisodeUpNext('2'),
              'Market two',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(_l10n.seriesStripEpisodeNotWatched('3')),
          findsOneWidget,
        );
      });
    });

    group('interactions', () {
      testWidgets('retries a failed first page', (tester) async {
        givenState(
          const SeriesDiscoveryState(status: SeriesDiscoveryStatus.failure),
        );
        await tester.pumpWidget(buildView());

        expect(find.text(_l10n.seriesDiscoveryErrorTitle), findsOneWidget);
        await tester.tap(find.text(_l10n.seriesDiscoveryRetry));
        await tester.pump();

        verify(cubit.load).called(1);
      });

      testWidgets('retries a failed next page', (tester) async {
        givenState(
          SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [
              [_series()],
            ],
            nextCursor: 'c1',
            loadMoreFailed: true,
          ),
        );
        await tester.pumpWidget(buildView());

        await scrollUntilTappable(
          tester,
          find.text(_l10n.seriesDiscoveryRetry),
          200,
          scrollable: find
              .descendant(
                of: find.byKey(const Key('series-tab-content')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.tap(find.text(_l10n.seriesDiscoveryRetry));
        await tester.pump();

        verify(cubit.retryLoadMore).called(1);
      });
    });

    group('navigation', () {
      testWidgets('refreshes watched episodes once back from the series', (
        tester,
      ) async {
        final back = Completer<void>();
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) => back.future);
        givenState(
          SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [
              [_series()],
            ],
          ),
        );
        await tester.pumpWidget(buildView());

        await tester.tap(find.text('Night markets'));
        await tester.pump();
        verifyNever(cubit.refreshProgress);

        back.complete();
        await tester.pump();
        verify(cubit.refreshProgress).called(1);
      });

      testWidgets('a summary hands the series page no list to play from', (
        tester,
      ) async {
        givenState(
          SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [
              [_series()],
            ],
          ),
        );
        await tester.pumpWidget(buildView());

        await tester.tap(find.text('Market two'));
        await tester.pump();

        final extra =
            verify(
                  () => goRouter.push<void>(
                    any(),
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as CuratedListRouteExtra;
        expect(extra.list, isNull);
        expect(extra.videoIds, isNull);
      });

      testWidgets('a completed series hands the series page its list', (
        tester,
      ) async {
        final series = _series(complete: true);
        givenState(
          SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [
              [series],
            ],
          ),
        );
        await tester.pumpWidget(buildView());

        await tester.tap(find.text('Market two'));
        await tester.pump();

        final extra =
            verify(
                  () => goRouter.push<void>(
                    any(),
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as CuratedListRouteExtra;
        expect(extra.list, equals(series.list));
        expect(extra.videoIds, equals(series.list.videoEventIds));
      });

      testWidgets('the header opens the series page', (tester) async {
        givenState(
          SeriesDiscoveryState(
            status: SeriesDiscoveryStatus.success,
            pages: [
              [_series()],
            ],
          ),
        );
        await tester.pumpWidget(buildView());

        await tester.tap(find.text('Night markets'));
        await tester.pump();

        final location =
            verify(
                  () => goRouter.push<void>(
                    captureAny(),
                    extra: any(named: 'extra'),
                  ),
                ).captured.single
                as String;
        final uri = Uri.parse(location);
        expect(
          uri.pathSegments,
          containsAllInOrder([_author, 'night-markets']),
        );
        expect(uri.queryParameters, isNot(contains('play')));
        verify(cubit.refreshProgress).called(1);
      });

      testWidgets(
        'an episode of a summary opens the player at its own place',
        (tester) async {
          givenState(
            SeriesDiscoveryState(
              status: SeriesDiscoveryStatus.success,
              pages: [
                [_series()],
              ],
            ),
          );
          await tester.pumpWidget(buildView());

          await tester.tap(find.text('Market two'));
          await tester.pump();

          final location =
              verify(
                    () => goRouter.push<void>(
                      captureAny(),
                      extra: any(named: 'extra'),
                    ),
                  ).captured.single
                  as String;
          expect(Uri.parse(location).queryParameters['play'], '1');
        },
      );

      testWidgets(
        'an episode of a completed series opens at its list position',
        (tester) async {
          givenState(
            SeriesDiscoveryState(
              status: SeriesDiscoveryStatus.success,
              pages: [
                [_series(complete: true)],
              ],
            ),
          );
          await tester.pumpWidget(buildView());

          await tester.tap(find.text('Market two'));
          await tester.pump();

          final location =
              verify(
                    () => goRouter.push<void>(
                      captureAny(),
                      extra: any(named: 'extra'),
                    ),
                  ).captured.single
                  as String;
          expect(Uri.parse(location).queryParameters['play'], '2');
        },
      );

      testWidgets(
        'an episode a completed series no longer holds opens its page',
        (tester) async {
          final summary = _series();
          givenState(
            SeriesDiscoveryState(
              status: SeriesDiscoveryStatus.success,
              pages: [
                [
                  summary.completedWith(
                    summary.list.copyWith(
                      videoEventIds: ['guest', '34236:$_author:episode-1'],
                    ),
                  ),
                ],
              ],
            ),
          );
          await tester.pumpWidget(buildView());

          await tester.tap(find.text('Market two'));
          await tester.pump();

          final location =
              verify(
                    () => goRouter.push<void>(
                      captureAny(),
                      extra: any(named: 'extra'),
                    ),
                  ).captured.single
                  as String;
          expect(Uri.parse(location).queryParameters, isNot(contains('play')));
        },
      );
    });
  });
  group(ExploreSeriesTab, () {
    late _MockCuratedListRepository repository;
    late _MockSeenVideosService seenVideos;

    setUp(() {
      repository = _MockCuratedListRepository();
      seenVideos = _MockSeenVideosService();
      when(
        () => repository.discoverSeries(limit: any(named: 'limit')),
      ).thenAnswer(
        (_) => Stream.value(SeriesDiscoveryPage(series: [_series()])),
      );
      when(() => seenVideos.lastSeenAt(any())).thenAnswer(
        (invocation) => invocation.positionalArguments.single == 'e1'
            ? DateTime(2026)
            : null,
      );
    });

    Widget buildTab() => testMaterialApp(
      theme: VineTheme.theme,
      additionalOverrides: [
        curatedListRepositoryProvider.overrideWithValue(repository),
        seenVideosServiceProvider.overrideWithValue(seenVideos),
        userProfileReactiveProvider.overrideWith(
          (ref, pubkey) => Stream.value(null),
        ),
      ],
      home: const Scaffold(body: ExploreSeriesTab()),
    );

    testWidgets('loads the first page and marks the episodes watched', (
      tester,
    ) async {
      await tester.pumpWidget(buildTab());
      await tester.pump();

      expect(find.text('Night markets'), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          _l10n.seriesDiscoveryEpisodeWithTitle(
            _l10n.seriesStripEpisodeWatched('1'),
            'Market one',
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('reads the series again when a block changes', (
      tester,
    ) async {
      await tester.pumpWidget(buildTab());
      await tester.pump();
      verify(
        () => repository.discoverSeries(limit: any(named: 'limit')),
      ).called(1);

      ProviderScope.containerOf(
        tester.element(find.byType(ExploreSeriesTab)),
      ).read(blocklistVersionProvider.notifier).increment();
      await tester.pump();

      verify(
        () => repository.discoverSeries(limit: any(named: 'limit')),
      ).called(1);
    });
  });
}
