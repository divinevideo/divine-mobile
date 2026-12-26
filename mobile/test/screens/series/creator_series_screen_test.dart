// ABOUTME: Tests for CreatorSeriesScreen: loading, a failed read and its retry,
// ABOUTME: no series, and the grid of every series by the creator.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/series/creator_series_screen.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/profile/profile_series_shelf.dart';
import 'package:openvine/widgets/series/series_shelf_card.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockSeenVideosService extends Mock implements SeenVideosService {}

final String _creator = testPubkeyFromSeed(1);

CuratedList _series(String id) => CuratedList(
  id: id,
  name: 'Series $id',
  pubkey: _creator,
  videoEventIds: ['34236:$_creator:$id-1', '34236:$_creator:$id-2'],
  createdAt: DateTime.utc(2026, 11, 30),
  updatedAt: DateTime.utc(2026, 11, 30),
  preservedTags: const [
    ['series', 'true'],
  ],
);

void main() {
  group(CreatorSeriesScreen, () {
    late _MockCuratedListRepository curatedListRepository;
    late _MockVideosRepository videosRepository;
    late _MockSeenVideosService seenVideos;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      curatedListRepository = _MockCuratedListRepository();
      videosRepository = _MockVideosRepository();
      seenVideos = _MockSeenVideosService();
      when(() => seenVideos.lastSeenAt(any())).thenReturn(null);
      when(
        () => videosRepository.getVideosForList(any(), includeFeedShape: false),
      ).thenAnswer((_) async => const []);
    });

    Future<void> pumpScreen(WidgetTester tester) async {
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.seriesPlayer,
            ).overrideWithValue(true),
            curatedListRepositoryProvider.overrideWithValue(
              curatedListRepository,
            ),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            seenVideosServiceProvider.overrideWithValue(seenVideos),
          ],
          home: CreatorSeriesScreen(creatorPubkey: _creator),
        ),
      );
      await tester.pump();
    }

    group('renders', () {
      testWidgets('a progress indicator while the series are read', (
        tester,
      ) async {
        final read = Completer<List<CuratedList>>();
        when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenAnswer((_) => read.future);

        await pumpScreen(tester);

        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.byType(SeriesShelfCard), findsNothing);

        read.complete(const []);
        await tester.pump();
      });

      testWidgets('every series by the creator, three to a row', (
        tester,
      ) async {
        when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenAnswer(
          (_) async => [for (var i = 0; i < 5; i++) _series('s$i')],
        );

        await pumpScreen(tester);

        expect(find.text(l10n.seriesShelfTitle), findsOneWidget);
        expect(find.byType(SeriesShelfCard), findsNWidgets(5));
        expect(
          tester.getTopLeft(find.text('Series s3')).dy,
          greaterThan(tester.getTopLeft(find.text('Series s2')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Series s2')).dy,
          equals(tester.getTopLeft(find.text('Series s0')).dy),
        );
      });

      testWidgets('a message when the creator has no series', (tester) async {
        when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenAnswer((_) async => const []);

        await pumpScreen(tester);

        expect(find.text(l10n.seriesShelfEmpty), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('reads the series again after a failed read', (
        tester,
      ) async {
        var reads = 0;
        when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenAnswer((_) async {
          reads++;
          if (reads == 1) {
            throw const PublicCuratedListReadUnavailableException();
          }
          return [_series('story')];
        });

        await pumpScreen(tester);
        expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);

        await tester.tap(find.text(l10n.commonRetry));
        await tester.pump();
        await tester.pump();

        expect(reads, equals(2));
        expect(find.text(l10n.commonSomethingWentWrong), findsNothing);
        expect(find.byType(SeriesShelfCard), findsOneWidget);
      });

      testWidgets(
        'unmounts the shelf and redirects to the creator profile when '
        'seriesPlayer turns off',
        (tester) async {
          var seriesPlayerEnabled = true;
          final goRouter = MockGoRouter();
          when(goRouter.canPop).thenReturn(false);
          when(() => goRouter.go(any())).thenReturn(null);
          when(
            () => curatedListRepository.fetchPublicSeriesBy(_creator),
          ).thenAnswer((_) async => [_series('story')]);

          await tester.pumpWidget(
            MockGoRouterProvider(
              goRouter: goRouter,
              child: testMaterialApp(
                additionalOverrides: [
                  isFeatureEnabledProvider(
                    FeatureFlag.seriesPlayer,
                  ).overrideWith((_) => seriesPlayerEnabled),
                  curatedListRepositoryProvider.overrideWithValue(
                    curatedListRepository,
                  ),
                  videosRepositoryProvider.overrideWithValue(videosRepository),
                  seenVideosServiceProvider.overrideWithValue(seenVideos),
                ],
                home: CreatorSeriesScreen(creatorPubkey: _creator),
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(SeriesShelfScope), findsOneWidget);
          expect(find.byType(SeriesShelfCard), findsOneWidget);

          seriesPlayerEnabled = false;
          ProviderScope.containerOf(
            tester.element(find.byType(CreatorSeriesScreen)),
          ).invalidate(isFeatureEnabledProvider(FeatureFlag.seriesPlayer));
          await tester.pump();
          await tester.pump();

          expect(find.byType(SeriesShelfScope), findsNothing);
          expect(find.byType(SeriesShelfCard), findsNothing);
          verify(
            () => goRouter.go(
              RoutePaths.profileForNpub(NostrKeyUtils.encodePubKey(_creator)),
            ),
          ).called(1);
        },
      );

      testWidgets(
        'keeps a pushed route open when seriesPlayer turns off while covered '
        'and redirects to the creator profile on back',
        (tester) async {
          var seriesPlayerEnabled = true;
          final expectedProfilePath = RoutePaths.profileForNpub(
            NostrKeyUtils.encodePubKey(_creator),
          );
          when(
            () => curatedListRepository.fetchPublicSeriesBy(_creator),
          ).thenAnswer((_) async => [_series('story')]);

          final router = GoRouter(
            initialLocation: '/series',
            routes: [
              GoRoute(
                path: '/series',
                builder: (_, _) => CreatorSeriesScreen(creatorPubkey: _creator),
              ),
              GoRoute(
                path: '/list',
                builder: (_, _) => const Scaffold(body: Text('Pushed list')),
              ),
              GoRoute(
                path: expectedProfilePath,
                builder: (_, _) =>
                    const Scaffold(body: Text('Creator profile')),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            testProviderScope(
              additionalOverrides: [
                isFeatureEnabledProvider(
                  FeatureFlag.seriesPlayer,
                ).overrideWith((_) => seriesPlayerEnabled),
                curatedListRepositoryProvider.overrideWithValue(
                  curatedListRepository,
                ),
                videosRepositoryProvider.overrideWithValue(videosRepository),
                seenVideosServiceProvider.overrideWithValue(seenVideos),
              ],
              child: MaterialApp.router(
                theme: VineTheme.theme,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(SeriesShelfCard), findsOneWidget);

          unawaited(router.push('/list'));
          await tester.pumpAndSettle();
          expect(find.text('Pushed list'), findsOneWidget);

          // Flip seriesPlayer off while the grid is covered by /list.
          seriesPlayerEnabled = false;
          ProviderScope.containerOf(
            tester.element(find.text('Pushed list')),
          ).invalidate(isFeatureEnabledProvider(FeatureFlag.seriesPlayer));
          await tester.pumpAndSettle();

          // Pushed list remains open and undisturbed.
          expect(find.text('Pushed list'), findsOneWidget);
          expect(find.text('Creator profile'), findsNothing);

          // Popping back reveals the covered grid, which redirects to profile
          // without mounting the series shelf.
          router.pop();
          await tester.pumpAndSettle();

          expect(find.text('Creator profile'), findsOneWidget);
          expect(find.byType(SeriesShelfScope), findsNothing);
          expect(find.byType(SeriesShelfCard), findsNothing);
        },
      );

      testWidgets(
        'pops back to the profile and preserves the route beneath when pushed '
        'and seriesPlayer turns off',
        (tester) async {
          var seriesPlayerEnabled = true;
          when(
            () => curatedListRepository.fetchPublicSeriesBy(_creator),
          ).thenAnswer((_) async => [_series('story')]);

          final router = GoRouter(
            initialLocation: '/home',
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('Home')),
              ),
              GoRoute(
                path: '/profile',
                builder: (_, _) =>
                    const Scaffold(body: Text('Creator profile')),
              ),
              GoRoute(
                path: '/series',
                builder: (_, _) => CreatorSeriesScreen(creatorPubkey: _creator),
              ),
              GoRoute(
                path: '/list',
                builder: (_, _) => const Scaffold(body: Text('Pushed list')),
              ),
            ],
          );
          addTearDown(router.dispose);

          await tester.pumpWidget(
            testProviderScope(
              additionalOverrides: [
                isFeatureEnabledProvider(
                  FeatureFlag.seriesPlayer,
                ).overrideWith((_) => seriesPlayerEnabled),
                curatedListRepositoryProvider.overrideWithValue(
                  curatedListRepository,
                ),
                videosRepositoryProvider.overrideWithValue(videosRepository),
                seenVideosServiceProvider.overrideWithValue(seenVideos),
              ],
              child: MaterialApp.router(
                theme: VineTheme.theme,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
            ),
          );
          await tester.pumpAndSettle();

          unawaited(router.push('/profile'));
          await tester.pumpAndSettle();
          unawaited(router.push('/series'));
          await tester.pumpAndSettle();
          expect(find.byType(SeriesShelfCard), findsOneWidget);

          unawaited(router.push('/list'));
          await tester.pumpAndSettle();
          expect(find.text('Pushed list'), findsOneWidget);

          seriesPlayerEnabled = false;
          ProviderScope.containerOf(
            tester.element(find.text('Pushed list')),
          ).invalidate(isFeatureEnabledProvider(FeatureFlag.seriesPlayer));
          await tester.pumpAndSettle();

          // Pushed list stays open while seriesPlayer is turned off.
          expect(find.text('Pushed list'), findsOneWidget);

          // Popping back pops /series to /profile while keeping /home below.
          router.pop();
          await tester.pumpAndSettle();

          expect(find.text('Creator profile'), findsOneWidget);
          expect(router.canPop(), isTrue);
        },
      );
    });
  });
}
