// ABOUTME: Tests for ProfileSeriesShelf: when it shows, its cards' detail
// ABOUTME: lines, "See all", and opening a series or every series.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_shelf/series_shelf_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/widgets/profile/profile_series_shelf.dart';
import 'package:openvine/widgets/series/series_shelf_card.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockSeenVideosService extends Mock implements SeenVideosService {}

class _MockCommunityContentLabelService extends Mock
    implements CommunityContentLabelService {}

final String _creator = testPubkeyFromSeed(1);

CuratedList _series(String id, int episodes) => CuratedList(
  id: id,
  name: 'Series $id',
  pubkey: _creator,
  videoEventIds: [
    for (var i = 1; i <= episodes; i++) '34236:$_creator:$id-$i',
  ],
  createdAt: DateTime.utc(2026, 11, 30),
  updatedAt: DateTime.utc(2026, 11, 30),
  preservedTags: const [
    ['series', 'true'],
  ],
);

VideoEvent _episode(String dTag) => VideoEvent(
  id: '$dTag-event',
  pubkey: _creator,
  createdAt: 1778000000,
  content: '',
  timestamp: DateTime.utc(2026, 11, 26),
  videoUrl: 'https://example.com/$dTag.mp4',
  rawTags: {'d': dTag},
);

void main() {
  group(ProfileSeriesShelf, () {
    late _MockCuratedListRepository curatedListRepository;
    late _MockVideosRepository videosRepository;
    late _MockSeenVideosService seenVideos;
    late MockGoRouter goRouter;
    late Map<String, DateTime> lastSeen;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      curatedListRepository = _MockCuratedListRepository();
      videosRepository = _MockVideosRepository();
      seenVideos = _MockSeenVideosService();
      goRouter = MockGoRouter();
      lastSeen = {};
      when(
        () => seenVideos.lastSeenAt(any()),
      ).thenAnswer((invocation) => lastSeen[invocation.positionalArguments[0]]);
      when(
        () => videosRepository.getVideosForList(any(), includeFeedShape: false),
      ).thenAnswer((_) async => const []);
      when(
        () => goRouter.push<void>(any(), extra: any(named: 'extra')),
      ).thenAnswer((_) async {});
    });

    void answerSeries(List<CuratedList> series) => when(
      () => curatedListRepository.fetchPublicSeriesBy(_creator),
    ).thenAnswer((_) async => series);

    Future<void> pumpShelf(
      WidgetTester tester, {
      bool enabled = true,
      CommunityContentLabelService? communityLabels,
      Listenable? reloads,
      bool Function(VideoEvent)? hidesPreview,
    }) async {
      final shelf = ProfileSeriesShelf(creatorPubkey: _creator);
      await tester.pumpWidget(
        MockGoRouterProvider(
          goRouter: goRouter,
          child: testMaterialApp(
            additionalOverrides: [
              isFeatureEnabledProvider(
                FeatureFlag.seriesPlayer,
              ).overrideWithValue(enabled),
              curatedListRepositoryProvider.overrideWithValue(
                curatedListRepository,
              ),
              videosRepositoryProvider.overrideWithValue(videosRepository),
              seenVideosServiceProvider.overrideWithValue(seenVideos),
              curatedListThumbnailFilterProvider.overrideWith(
                (_) =>
                    (video) => hidesPreview?.call(video) ?? false,
              ),
              if (communityLabels != null) ...[
                isFeatureEnabledProvider(
                  FeatureFlag.communityContentWarnings,
                ).overrideWithValue(true),
                communityContentLabelServiceProvider.overrideWith(
                  (_) => communityLabels,
                ),
              ],
            ],
            home: Scaffold(
              body: SingleChildScrollView(
                child: reloads == null
                    ? shelf
                    : SeriesShelfScope(
                        creatorPubkey: _creator,
                        reloads: reloads,
                        child: shelf,
                      ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    group('under a profile scope', () {
      testWidgets('reads the series again when the profile refreshes', (
        tester,
      ) async {
        final reloads = ValueNotifier<int>(0);
        addTearDown(reloads.dispose);
        answerSeries([_series('story', 3)]);
        await pumpShelf(tester, reloads: reloads);
        expect(find.byType(SeriesShelfCard), findsOneWidget);

        answerSeries([_series('story', 3), _series('sequel', 2)]);
        reloads.value++;
        await tester.pump();
        await tester.pump();

        expect(find.byType(SeriesShelfCard), findsNWidgets(2));
        verify(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).called(2);
      });

      // The profile's videos grid drops a creator the viewer blocks or mutes
      // as soon as they do, so the shelf above it must too.
      testWidgets('reads the series again when the viewer blocks or mutes', (
        tester,
      ) async {
        final reloads = ValueNotifier<int>(0);
        addTearDown(reloads.dispose);
        answerSeries([_series('story', 3)]);
        await pumpShelf(tester, reloads: reloads);
        expect(find.byType(SeriesShelfCard), findsOneWidget);

        // The repository leaves out series by a blocked creator.
        answerSeries(const []);
        ProviderScope.containerOf(
          tester.element(find.byType(ProfileSeriesShelf)),
        ).read(blocklistVersionProvider.notifier).increment();
        await tester.pump();
        await tester.pump();

        expect(find.byType(SeriesShelfCard), findsNothing);
        verify(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).called(2);
      });

      // Content settings reach the shelf through the videos repository,
      // which is rebuilt when they change, so a new repository reads again.
      testWidgets('reads the episodes again when the videos repository '
          'changes', (tester) async {
        final reloads = ValueNotifier<int>(0);
        addTearDown(reloads.dispose);
        answerSeries([_series('story', 3)]);
        await pumpShelf(tester, reloads: reloads);

        final previous = videosRepository;
        videosRepository = _MockVideosRepository();
        when(
          () => videosRepository.getVideosForList(
            any(),
            includeFeedShape: false,
          ),
        ).thenAnswer((_) async => const []);
        await pumpShelf(tester, reloads: reloads);

        verify(
          () => previous.getVideosForList(any(), includeFeedShape: false),
        ).called(1);
        verify(
          () =>
              videosRepository.getVideosForList(any(), includeFeedShape: false),
        ).called(1);
      });

      testWidgets('recovers first-episode art when the capture-verified-only '
          'filter is relaxed', (tester) async {
        answerSeries([_series('story', 2)]);
        await pumpShelf(tester);
        expect(find.byType(VideoThumbnailWidget), findsNothing);

        when(
          () => videosRepository.getVideosForList(
            any(),
            includeFeedShape: false,
          ),
        ).thenAnswer((_) async => [_episode('story-1')]);
        ProviderScope.containerOf(tester.element(find.byType(SeriesShelfCard)))
            .read(videoProvenanceFilterVersionProvider.notifier)
            .increment();
        await tester.pump();
        await tester.pump();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      });
    });

    group('renders', () {
      testWidgets('nothing while series do not play in the series player', (
        tester,
      ) async {
        answerSeries([_series('story', 3)]);

        await pumpShelf(tester, enabled: false);

        expect(find.byType(SeriesShelfCard), findsNothing);
        verifyNever(() => curatedListRepository.fetchPublicSeriesBy(any()));
      });

      testWidgets('nothing when the creator has no series', (tester) async {
        answerSeries(const []);

        await pumpShelf(tester);

        expect(find.text(l10n.seriesShelfTitle), findsNothing);
      });

      testWidgets('a card per series, with its episode count', (
        tester,
      ) async {
        answerSeries([_series('story', 3), _series('diary', 1)]);

        await pumpShelf(tester);

        expect(find.text(l10n.seriesShelfTitle), findsOneWidget);
        expect(find.byType(SeriesShelfCard), findsNWidgets(2));
        expect(
          find.text(l10n.seriesSheetEpisodeCount(3, '3')),
          findsOneWidget,
        );
        expect(
          find.text(l10n.seriesSheetEpisodeCount(1, '1')),
          findsOneWidget,
        );
      });

      testWidgets('how far the viewer got in a series they started', (
        tester,
      ) async {
        answerSeries([_series('story', 3)]);
        when(
          () =>
              videosRepository.getVideosForList(any(), includeFeedShape: false),
        ).thenAnswer((_) async => [_episode('story-1'), _episode('story-2')]);
        lastSeen = {'story-2-event': DateTime.utc(2026, 12)};

        await pumpShelf(tester);

        expect(find.text(l10n.seriesShelfProgress('2', '3')), findsOneWidget);
      });

      testWidgets('"See all" only once there are '
          '${ProfileSeriesShelf.seeAllThreshold} series', (tester) async {
        answerSeries([for (var i = 0; i < 3; i++) _series('s$i', 2)]);
        await pumpShelf(tester);
        expect(find.text(l10n.seriesShelfSeeAll), findsNothing);

        answerSeries([for (var i = 0; i < 4; i++) _series('s$i', 2)]);
        // A new creator key re-reads the series.
        await tester.pumpWidget(const SizedBox.shrink());
        await pumpShelf(tester);
        expect(find.text(l10n.seriesShelfSeeAll), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('"See all" opens every series by the creator and refreshes '
          'progress on return', (tester) async {
        answerSeries([
          _series('story', 3),
          for (var i = 1; i < 4; i++) _series('s$i', 2),
        ]);
        when(
          () => videosRepository.getVideosForList(
            any(),
            includeFeedShape: false,
          ),
        ).thenAnswer((_) async => [_episode('story-1'), _episode('story-2')]);
        await pumpShelf(tester);
        expect(find.text(l10n.seriesSheetEpisodeCount(3, '3')), findsOneWidget);

        lastSeen = {'story-2-event': DateTime.utc(2026, 12)};
        await tester.tap(find.text(l10n.seriesShelfSeeAll));
        await tester.pump();

        verify(
          () => goRouter.push<void>(
            RoutePaths.creatorSeriesFor(_creator),
            extra: any(named: 'extra'),
          ),
        ).called(1);
        expect(find.text(l10n.seriesShelfProgress('2', '3')), findsOneWidget);
      });

      testWidgets('a card opens its series and, on the way back, shows '
          'what the viewer watched meanwhile', (tester) async {
        answerSeries([_series('story', 3)]);
        when(
          () =>
              videosRepository.getVideosForList(any(), includeFeedShape: false),
        ).thenAnswer((_) async => [_episode('story-1'), _episode('story-2')]);
        await pumpShelf(tester);
        expect(find.text(l10n.seriesSheetEpisodeCount(3, '3')), findsOneWidget);

        lastSeen = {'story-1-event': DateTime.utc(2026, 12)};
        await tester.tap(find.byType(SeriesShelfCard));
        await tester.pump();

        verify(
          () => goRouter.push<void>(
            RoutePaths.curatedListByAuthorFor(
              pubkey: _creator,
              listId: 'story',
            ),
            extra: any(named: 'extra'),
          ),
        ).called(1);
        expect(find.text(l10n.seriesShelfProgress('1', '3')), findsOneWidget);
      });
    });

    group('creator warnings', () {
      setUp(() => answerSeries([_series('story', 2)]));

      void answerEpisodes(List<String> coverWarnings) =>
          when(
            () => videosRepository.getVideosForList(
              any(),
              includeFeedShape: false,
            ),
          ).thenAnswer(
            (_) async => [
              _episode('story-1').copyWith(contentWarningLabels: coverWarnings),
              _episode('story-2'),
            ],
          );

      testWidgets('shows the cover of an episode with no warning (control)', (
        tester,
      ) async {
        answerEpisodes(const []);

        await pumpShelf(tester);
        await tester.pump();

        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      });

      testWidgets('shows the chosen episode itself, not the image saved for '
          'other apps', (tester) async {
        debugImageCacheOverride = createMockMediaCacheManager();
        addTearDown(() => debugImageCacheOverride = null);
        const savedUrl = 'https://example.com/saved-cover.jpg';
        answerSeries([
          _series('story', 2).copyWith(
            imageUrl: savedUrl,
            thumbnailEventId: '34236:$_creator:story-2',
          ),
        ]);
        answerEpisodes(const []);

        await pumpShelf(tester);
        await tester.pump();

        final shown = tester.widget<VideoThumbnailWidget>(
          find.byType(VideoThumbnailWidget),
        );
        expect(shown.video.id, equals('story-2-event'));
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is VineCachedImage && widget.imageUrl == savedUrl,
          ),
          findsNothing,
        );
      });

      for (final coverEpisodeVisible in [false, true]) {
        testWidgets('shows series art only after resolving a visible first '
            'episode ($coverEpisodeVisible)', (tester) async {
          debugImageCacheOverride = createMockMediaCacheManager();
          addTearDown(() => debugImageCacheOverride = null);
          const coverUrl = 'https://example.com/series-cover.jpg';
          answerSeries([_series('story', 2).copyWith(imageUrl: coverUrl)]);
          final episodes = Completer<List<VideoEvent>>();
          when(
            () => videosRepository.getVideosForList(
              any(),
              includeFeedShape: false,
            ),
          ).thenAnswer((_) => episodes.future);

          await pumpShelf(tester);
          final cover = find.byWidgetPredicate(
            (widget) =>
                widget is VineCachedImage && widget.imageUrl == coverUrl,
          );
          expect(find.byType(SeriesShelfCard), findsOneWidget);
          expect(cover, findsNothing);

          episodes.complete([
            if (coverEpisodeVisible) _episode('story-1'),
            _episode('story-2'),
          ]);
          await tester.pump();
          expect(find.byType(SeriesShelfCard), findsOneWidget);
          expect(cover, coverEpisodeVisible ? findsOneWidget : findsNothing);
        });
      }

      testWidgets('withdraws loaded shelf art when the preview policy '
          'rejects its first episode', (tester) async {
        debugImageCacheOverride = createMockMediaCacheManager();
        addTearDown(() => debugImageCacheOverride = null);
        const coverUrl = 'https://example.com/series-cover.jpg';
        answerSeries([_series('story', 2).copyWith(imageUrl: coverUrl)]);
        answerEpisodes(const []);
        var hidden = false;

        await pumpShelf(tester, hidesPreview: (_) => hidden);
        final cover = find.byWidgetPredicate(
          (widget) => widget is VineCachedImage && widget.imageUrl == coverUrl,
        );
        expect(cover, findsOneWidget);

        hidden = true;
        ProviderScope.containerOf(tester.element(find.byType(SeriesShelfCard)))
            .invalidate(curatedListThumbnailFilterProvider);
        await tester.pump();

        expect(find.byType(SeriesShelfCard), findsOneWidget);
        expect(cover, findsNothing);
        verify(
          () => videosRepository.getVideosForList(
            any(),
            includeFeedShape: false,
          ),
        ).called(1);
      });

      testWidgets(
        'withholds a cover whose creator warning has a reason Divine has no '
        'label for',
        (tester) async {
          answerEpisodes(const ['flashing images']);

          await pumpShelf(tester);
          await tester.pump();

          expect(find.byType(SeriesShelfCard), findsOneWidget);
          expect(find.byType(VideoThumbnailWidget), findsNothing);
        },
      );
    });

    group('community warnings', () {
      late _MockCommunityContentLabelService communityLabels;

      setUp(() {
        communityLabels = _MockCommunityContentLabelService();
        registerFallbackValue(_episode('fallback'));
        registerFallbackValue(() => true);
        when(() => communityLabels.prefetch(any())).thenAnswer((_) async {});
        when(
          () => communityLabels.prefetchPreview(
            any(),
            isMounted: any(named: 'isMounted'),
          ),
        ).thenAnswer((_) async {});
        when(() => communityLabels.warnLabelsFor(any())).thenReturn({});
        when(() => communityLabels.remainingValidity(any())).thenReturn(
          const Duration(minutes: 5),
        );
        when(() => communityLabels.hasCompleteResultFor(any())).thenAnswer(
          (call) =>
              communityLabels.remainingValidity(
                call.positionalArguments.single as VideoEvent,
              ) !=
              null,
        );
        answerSeries([_series('story', 3)]);
        when(
          () =>
              videosRepository.getVideosForList(any(), includeFeedShape: false),
        ).thenAnswer((_) async => [_episode('story-1'), _episode('story-2')]);
      });

      testWidgets('a chosen cover needs a current successful warning lookup', (
        tester,
      ) async {
        answerSeries([
          _series('story', 2).copyWith(
            thumbnailEventId: '34236:$_creator:story-2',
          ),
        ]);
        final read = Completer<void>();
        Duration? validity;
        when(() => communityLabels.remainingValidity(any())).thenAnswer(
          (_) => validity,
        );
        when(
          () => communityLabels.prefetchPreview(
            any(),
            isMounted: any(named: 'isMounted'),
          ),
        ).thenAnswer((_) => read.future);
        await pumpShelf(tester, communityLabels: communityLabels);
        await tester.pump();
        expect(find.byType(SeriesShelfCard), findsOneWidget);
        expect(find.byType(VideoThumbnailWidget), findsNothing);

        validity = const Duration(minutes: 5);
        read.complete();
        await tester.pump();
        await tester.pump();
        final shown = tester.widget<VideoThumbnailWidget>(
          find.byType(VideoThumbnailWidget),
        );
        expect(shown.video.id, equals('story-2-event'));

        // Expiry followed by an unavailable lookup must cover it again.
        validity = null;
        await tester.pump(const Duration(minutes: 5));
        await tester.pump();
        expect(find.byType(VideoThumbnailWidget), findsNothing);
        verify(
          () => communityLabels.prefetchPreview(
            any(),
            isMounted: any(named: 'isMounted'),
          ),
        ).called(2);
      });

      testWidgets('fetches the warnings of the episode that covers the card', (
        tester,
      ) async {
        await pumpShelf(tester, communityLabels: communityLabels);
        await tester.pump();

        final prefetched = verify(
          () => communityLabels.prefetchPreview(
            captureAny(),
            isMounted: any(named: 'isMounted'),
          ),
        ).captured;
        expect(prefetched, hasLength(1));
        expect((prefetched.single as VideoEvent).id, equals('story-1-event'));
        // Not warned, so the episode covers the card.
        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      });

      testWidgets('asks again when the shelf changes, as the service keeps a '
          'warning only for a while', (tester) async {
        await pumpShelf(tester, communityLabels: communityLabels);
        await tester.pump();
        verify(
          () => communityLabels.prefetchPreview(
            any(),
            isMounted: any(named: 'isMounted'),
          ),
        ).called(1);

        lastSeen = {'story-1-event': DateTime.utc(2026, 12)};
        tester
            .element(find.byType(SeriesShelfCard))
            .read<SeriesShelfCubit>()
            .refreshProgress();
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.seriesShelfProgress('1', '3')), findsOneWidget);
        verify(() => communityLabels.prefetch(any())).called(1);
      });

      testWidgets('a successful empty retry reveals the cover on return', (
        tester,
      ) async {
        final watching = Completer<void>();
        final retry = Completer<void>();
        Duration? validity;
        when(() => communityLabels.remainingValidity(any())).thenAnswer(
          (_) => validity,
        );
        when(() => goRouter.push<void>(any(), extra: any(named: 'extra')))
            .thenAnswer((_) => watching.future);
        await pumpShelf(tester, communityLabels: communityLabels);
        await tester.pump();
        expect(find.byType(VideoThumbnailWidget), findsNothing);
        when(() => communityLabels.prefetch(any()))
            .thenAnswer((_) => retry.future);
        await tester.tap(find.byType(SeriesShelfCard));
        watching.complete();
        await tester.pump();
        expect(find.byType(VideoThumbnailWidget), findsNothing);

        validity = const Duration(minutes: 5);
        retry.complete();
        await tester.pump();
        await tester.pump();
        expect(find.byType(VideoThumbnailWidget), findsOneWidget);
      });

      testWidgets('asks again on coming back from the series', (tester) async {
        final watching = Completer<void>();
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) => watching.future);
        await pumpShelf(tester, communityLabels: communityLabels);
        await tester.pump();
        verify(
          () => communityLabels.prefetchPreview(
            any(),
            isMounted: any(named: 'isMounted'),
          ),
        ).called(1);

        await tester.tap(find.byType(SeriesShelfCard));
        await tester.pump();
        verifyNever(() => communityLabels.prefetch(any()));

        watching.complete();
        await tester.pump();

        verify(() => communityLabels.prefetch(any())).called(1);
      });

      testWidgets('withholds a cover the community warned about', (
        tester,
      ) async {
        when(
          () => communityLabels.warnLabelsFor(any()),
        ).thenReturn({'nudity'});

        await pumpShelf(tester, communityLabels: communityLabels);

        expect(find.byType(SeriesShelfCard), findsOneWidget);
        expect(find.byType(VideoThumbnailWidget), findsNothing);
      });

      testWidgets(
        'prefetches and withholds a warned cover when community warnings turn '
        'on while mounted',
        (tester) async {
          var warningsEnabled = false;
          var warnLabels = <String>{};
          when(
            () => communityLabels.warnLabelsFor(any()),
          ).thenAnswer((_) => warnLabels);
          when(
            () => communityLabels.prefetchPreview(
              any(),
              isMounted: any(named: 'isMounted'),
            ),
          ).thenAnswer((_) async {
            warnLabels = {'nudity'};
          });

          await tester.pumpWidget(
            MockGoRouterProvider(
              goRouter: goRouter,
              child: testMaterialApp(
                additionalOverrides: [
                  isFeatureEnabledProvider(
                    FeatureFlag.seriesPlayer,
                  ).overrideWithValue(true),
                  isFeatureEnabledProvider(
                    FeatureFlag.communityContentWarnings,
                  ).overrideWith((_) => warningsEnabled),
                  communityContentLabelServiceProvider.overrideWith(
                    (_) => communityLabels,
                  ),
                  curatedListRepositoryProvider.overrideWithValue(
                    curatedListRepository,
                  ),
                  videosRepositoryProvider.overrideWithValue(videosRepository),
                  seenVideosServiceProvider.overrideWithValue(seenVideos),
                  curatedListThumbnailFilterProvider.overrideWithValue(
                    (_) => false,
                  ),
                ],
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: ProfileSeriesShelf(creatorPubkey: _creator),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          verifyNever(
            () => communityLabels.prefetchPreview(
              any(),
              isMounted: any(named: 'isMounted'),
            ),
          );
          expect(find.byType(VideoThumbnailWidget), findsOneWidget);

          warningsEnabled = true;
          ProviderScope.containerOf(
            tester.element(find.byType(ProfileSeriesShelf)),
          ).invalidate(
            isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
          );
          await tester.pump();

          verify(
            () => communityLabels.prefetchPreview(
              any(),
              isMounted: any(named: 'isMounted'),
            ),
          ).called(1);
          expect(find.byType(VideoThumbnailWidget), findsNothing);
        },
      );
    });
  });
}
