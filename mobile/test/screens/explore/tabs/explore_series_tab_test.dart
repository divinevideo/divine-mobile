// ABOUTME: Tests for Explore's Series tab view: loading, empty and error
// ABOUTME: states, series rows with watched and next episodes, and taps.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_cubit.dart';
import 'package:openvine/features/series_discovery/view/series_discovery_row.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/screens/explore/tabs/explore_series_tab.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../../helpers/go_router.dart';
import '../../../helpers/scroll.dart';
import '../../../helpers/test_helpers.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockSeriesDiscoveryCubit extends MockCubit<SeriesDiscoveryState>
    implements SeriesDiscoveryCubit {}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockSeenVideosService extends Mock implements SeenVideosService {}

class _MockCuratedListService extends Mock implements CuratedListService {}

class _MockTagPublisher extends Mock implements VideoSeriesTagPublisher {}

/// A list store that holds none of the series it is asked for, so the New
/// series sheet's episode step shows a message instead of the owner's videos.
class _NoLists extends CuratedListsState {
  _NoLists(this._service);

  final CuratedListService _service;

  @override
  CuratedListService get service => _service;

  @override
  Future<List<CuratedList>> build() async => const [];
}

class _MockVideosRepository extends Mock implements VideosRepository {}

final _hideAllCoversProvider = NotifierProvider<_HideAllCovers, bool>(
  _HideAllCovers.new,
);

class _HideAllCovers extends Notifier<bool> {
  @override
  bool build() => false;

  void hideAll() => state = true;
}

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

    Widget buildView({List<Override> overrides = const []}) => testMaterialApp(
      theme: VineTheme.theme,
      additionalOverrides: [
        userProfileReactiveProvider.overrideWith(
          (ref, pubkey) => Stream.value(null),
        ),
        ...overrides,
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
      testWidgets(
        'shows covers and titles only for episodes the thumbnail policy '
        'allows',
        (
          tester,
        ) async {
          debugImageCacheOverride = createMockMediaCacheManager();
          addTearDown(() => debugImageCacheOverride = null);
          const allowedUrl = 'https://example.com/allowed.jpg';
          const hiddenUrl = 'https://example.com/hidden.jpg';
          final allowed = TestHelpers.createVideoEvent(
            id: 'e1',
            pubkey: _author,
            thumbnailUrl: allowedUrl,
          );
          final hidden = TestHelpers.createVideoEvent(
            id: 'e2',
            pubkey: _author,
            thumbnailUrl: hiddenUrl,
          );
          final videos = _MockVideosRepository();
          final metadata = Completer<List<VideoEvent>>();
          final refreshedMetadata = Completer<List<VideoEvent>>();
          when(
            () => videos.getVideosForList(
              ['e1', 'e2', 'e3'],
              includeFeedShape: false,
              onContentFiltered: any(named: 'onContentFiltered'),
            ),
          ).thenAnswer(
            (_) => metadata.isCompleted
                ? refreshedMetadata.future
                : metadata.future,
          );
          final series = DiscoveredSeries(
            list: _series().list,
            episodeCount: 3,
            episodes: const [
              DiscoveredSeriesEpisode(
                number: 1,
                videoId: 'e1',
                title: 'Allowed episode',
                thumbnailUrl: 'https://example.com/index-preview.jpg',
              ),
              DiscoveredSeriesEpisode(
                number: 2,
                videoId: 'e2',
                title: 'Hidden cover',
                thumbnailUrl: hiddenUrl,
              ),
              DiscoveredSeriesEpisode(
                number: 3,
                videoId: 'e3',
                thumbnailUrl: 'https://example.com/unverified.jpg',
              ),
            ],
          );
          givenState(
            SeriesDiscoveryState(
              status: SeriesDiscoveryStatus.success,
              pages: [
                [series],
              ],
            ),
          );

          await tester.pumpWidget(
            buildView(
              overrides: [
                videosRepositoryProvider.overrideWithValue(videos),
                curatedListThumbnailFilterProvider.overrideWith((ref) {
                  final hideAll = ref.watch(_hideAllCoversProvider);
                  return (video) => hideAll || video.id == hidden.id;
                }),
                curatedListThumbnailPolicyInitializedProvider.overrideWith(
                  (ref) async {},
                ),
              ],
            ),
          );
          expect(find.byType(VineCachedImage), findsNothing);
          expect(find.text('Hidden cover'), findsOneWidget);

          metadata.complete([allowed, hidden]);
          await tester.pump();
          expect(
            tester
                .widget<VineCachedImage>(find.byType(VineCachedImage))
                .imageUrl,
            allowedUrl,
          );
          expect(find.text('Hidden cover'), findsNothing);
          expect(
            find.text(_l10n.videoSeriesEpisodeBadgeSemanticLabel('2')),
            findsOneWidget,
          );
          expect(find.text('Allowed episode'), findsOneWidget);

          final container = ProviderScope.containerOf(
            tester.element(find.byType(ExploreSeriesView)),
          );
          container.read(_hideAllCoversProvider.notifier).hideAll();
          await tester.pump();
          expect(find.byType(VineCachedImage), findsNothing);
          expect(find.text('Hidden cover'), findsNothing);

          refreshedMetadata.complete([allowed, hidden]);
          await tester.pump();
          expect(find.byType(VineCachedImage), findsNothing);
        },
      );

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

    Widget buildTab({
      bool selector = false,
      CreateSeriesForPublish? createSeries,
      MockGoRouter? goRouter,
    }) => testMaterialApp(
      theme: VineTheme.theme,
      additionalOverrides: [
        curatedListRepositoryProvider.overrideWithValue(repository),
        seenVideosServiceProvider.overrideWithValue(seenVideos),
        userProfileReactiveProvider.overrideWith(
          (ref, pubkey) => Stream.value(null),
        ),
        isFeatureEnabledProvider(
          FeatureFlag.seriesTabSelector,
        ).overrideWithValue(selector),
        createSeriesForPublishProvider.overrideWithValue(createSeries),
        curatedListsStateProvider.overrideWith(() {
          final service = _MockCuratedListService();
          when(() => service.lists).thenReturn(const []);
          return _NoLists(service);
        }),
        canPostIntoSeriesProvider.overrideWithValue(true),
        videoSeriesTagPublisherProvider.overrideWithValue(_MockTagPublisher()),
      ],
      home: MockGoRouterProvider(
        goRouter: goRouter ?? MockGoRouter(),
        child: const Scaffold(body: ExploreSeriesTab()),
      ),
    );

    Finder icon(DivineIconName name) => find.byWidgetPredicate(
      (widget) => widget is DivineIcon && widget.icon == name,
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

    group('selector', () {
      testWidgets('is not there while its flag is off', (tester) async {
        await tester.pumpWidget(buildTab());
        await tester.pump();

        expect(find.text('Night markets'), findsOneWidget);
        expect(
          find.byType(CollapsingToggle<SeriesDiscoveryOrder>),
          findsNothing,
        );
        expect(icon(DivineIconName.plus), findsNothing);
      });

      testWidgets('shows the newest series first, over the series', (
        tester,
      ) async {
        await tester.pumpWidget(buildTab(selector: true));
        await tester.pump();

        expect(find.text(_l10n.exploreTabNew), findsOneWidget);
        expect(find.text('Night markets'), findsOneWidget);
        verify(
          () => repository.discoverSeries(limit: any(named: 'limit')),
        ).called(1);
      });

      testWidgets('reads the popular series when Popular is chosen', (
        tester,
      ) async {
        when(
          () => repository.discoverSeries(
            limit: any(named: 'limit'),
            order: SeriesDiscoveryOrder.popular,
          ),
        ).thenAnswer(
          (_) => Stream.value(const SeriesDiscoveryPage(series: [])),
        );
        await tester.pumpWidget(buildTab(selector: true));
        await tester.pump();

        await tester.tap(icon(DivineIconName.trendUp));
        await tester.pumpAndSettle();

        verify(
          () => repository.discoverSeries(
            limit: any(named: 'limit'),
            order: SeriesDiscoveryOrder.popular,
          ),
        ).called(1);
        expect(find.text('Night markets'), findsNothing);
        expect(find.text(_l10n.seriesDiscoveryEmptyTitle), findsOneWidget);
        expect(find.text(_l10n.exploreTabPopular), findsOneWidget);
      });

      testWidgets('keeps Popular when a block changes', (tester) async {
        when(
          () => repository.discoverSeries(
            limit: any(named: 'limit'),
            order: SeriesDiscoveryOrder.popular,
          ),
        ).thenAnswer(
          (_) => Stream.value(const SeriesDiscoveryPage(series: [])),
        );
        await tester.pumpWidget(buildTab(selector: true));
        await tester.pump();
        await tester.tap(icon(DivineIconName.trendUp));
        await tester.pumpAndSettle();
        clearInteractions(repository);

        ProviderScope.containerOf(
          tester.element(find.byType(ExploreSeriesTab)),
        ).read(blocklistVersionProvider.notifier).increment();
        await tester.pumpAndSettle();

        verify(
          () => repository.discoverSeries(
            limit: any(named: 'limit'),
            order: SeriesDiscoveryOrder.popular,
          ),
        ).called(1);
        verifyNever(
          () => repository.discoverSeries(limit: any(named: 'limit')),
        );
      });

      testWidgets('keeps the create button off while no series can be made', (
        tester,
      ) async {
        await tester.pumpWidget(buildTab(selector: true));
        await tester.pump();

        final button = tester.widget<DivineIconButton>(
          find.ancestor(
            of: icon(DivineIconName.plus),
            matching: find.byType(DivineIconButton),
          ),
        );
        expect(button.onPressed, isNull);
      });

      testWidgets('creates a series and opens its page once it is left', (
        tester,
      ) async {
        final created = ExistingVideoSeries(
          '30005:$_author:new-series',
          name: 'Road trip',
        );
        final requests = <NewVideoSeries>[];
        final goRouter = MockGoRouter();
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});
        await tester.pumpWidget(
          buildTab(
            selector: true,
            goRouter: goRouter,
            createSeries: (request) async {
              requests.add(request);
              return created;
            },
          ),
        );
        await tester.pump();

        await tester.tap(icon(DivineIconName.plus));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Road trip');
        await tester.pump();
        await tester.tap(
          find.widgetWithText(DivineButton, _l10n.seriesCreateNext),
        );
        await tester.pumpAndSettle();

        expect(requests, [const NewVideoSeries(name: 'Road trip')]);
        verifyNever(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        );

        await tester.tap(
          find.widgetWithText(DivineButton, _l10n.seriesCreateSkip),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(DivineButton, _l10n.seriesCreateSkip).last,
        );
        await tester.pumpAndSettle();

        final captured = verify(
          () => goRouter.push<void>(
            captureAny(),
            extra: captureAny(named: 'extra'),
          ),
        ).captured;
        expect(
          Uri.parse(captured[0] as String).pathSegments,
          containsAllInOrder([_author, 'new-series']),
        );
        final extra = captured[1] as CuratedListRouteExtra;
        expect(extra.listName, 'Road trip');
        expect(extra.authorPubkey, _author);
      });
    });
  });
}
