// ABOUTME: Tests for the page of lists that hold a video: what its route asks
// ABOUTME: for, loading, empty and incomplete states, and where taps lead.

import 'package:bloc_test/bloc_test.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nip19/nip19_tlv.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/screens/video_lists/video_lists_screen.dart';
import 'package:openvine/screens/video_lists/video_lists_view.dart';
import 'package:openvine/widgets/curated_list_row.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockVideoListsCubit extends MockCubit<VideoListsState>
    implements VideoListsCubit {}

const _eventId =
    '5555555555555555555555555555555555555555555555555555555555555555';
final String _creator = testPubkeyFromSeed(1);
final String _curator = testPubkeyFromSeed(2);
final String _address = '34236:$_creator:clip';

CuratedList _list(String id) => CuratedList(
  id: id,
  name: 'List $id',
  pubkey: _curator,
  videoEventIds: [_address],
  createdAt: DateTime.utc(2026, 11),
  updatedAt: DateTime.utc(2026, 11),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoListsScreen, () {
    late _MockCuratedListRepository repository;

    setUpAll(() => registerFallbackValue(const CuratedListVideo(eventId: '')));

    setUp(() {
      repository = _MockCuratedListRepository();
      when(() => repository.fetchPublicListsHolding(any())).thenAnswer(
        (_) async => ListsHoldingVideo(lists: [_list('a')], isComplete: true),
      );
      when(
        () => repository.resolveListCovers(
          any(),
        ),
      ).thenAnswer(
        (invocation) async => (
          lists: invocation.positionalArguments.single as List<CuratedList>,
          covers: const <String, VideoEvent>{},
        ),
      );
    });

    /// The app's own lists route, so the page is built from the location
    /// exactly as a link or a push reaches it.
    GoRoute listsRoute() => videoRoutes().whereType<GoRoute>().singleWhere(
      (route) => route.name == VideoListsScreen.routeName,
    );

    Future<GoRouter> pumpRoute(WidgetTester tester, String location) async {
      final router = GoRouter(
        initialLocation: location,
        routes: [
          GoRoute(
            path: VideoDetailScreen.path,
            builder: (_, _) => const Scaffold(body: Text('video detail')),
          ),
          listsRoute(),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        testProviderScope(
          additionalOverrides: [
            curatedListRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    CuratedListVideo askedFor() =>
        verify(
              () => repository.fetchPublicListsHolding(captureAny()),
            ).captured.single
            as CuratedListVideo;

    group('route', () {
      testWidgets('asks by the event id and the coordinate it carries', (
        tester,
      ) async {
        await pumpRoute(
          tester,
          VideoListsRouteData(eventId: _eventId, a: _address).location,
        );

        final video = askedFor();
        expect(video.eventId, equals(_eventId));
        expect(video.address, equals(_address));
        expect(find.text('List a'), findsOneWidget);
      });

      testWidgets('asks by the coordinate an naddr link carries', (
        tester,
      ) async {
        final naddr = NIP19Tlv.encodeNaddr(
          Naddr(id: 'clip', author: _creator, kind: 34236),
        );

        await pumpRoute(tester, VideoListsRouteData(eventId: naddr).location);

        final video = askedFor();
        expect(video.address, equals(_address));
        expect(video.eventId, isEmpty);
      });

      testWidgets('shows an error for an id that is no video', (tester) async {
        await pumpRoute(
          tester,
          const VideoListsRouteData(eventId: 'note1notavideo').location,
        );

        expect(find.byType(RouteErrorScreen), findsOneWidget);
        verifyNever(() => repository.fetchPublicListsHolding(any()));
      });

      testWidgets('back from a link lands on the video', (tester) async {
        final router = await pumpRoute(
          tester,
          VideoListsRouteData(eventId: _eventId, a: _address).location,
        );
        expect(router.canPop(), isFalse);

        await tester.tap(find.bySemanticsLabel(l10n.commonBack));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('video detail'), findsOneWidget);
      });
    });
  });

  group(VideoListsView, () {
    late _MockVideoListsCubit cubit;

    setUp(() {
      cubit = _MockVideoListsCubit();
    });

    Widget buildSubject() => testMaterialApp(
      home: BlocProvider<VideoListsCubit>.value(
        value: cubit,
        child: const VideoListsView(videoRouteId: _eventId),
      ),
    );

    group('renders', () {
      testWidgets('a spinner while the lists are read', (tester) async {
        when(() => cubit.state).thenReturn(const VideoListsState());

        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.videoListsTitle), findsOneWidget);
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.text(l10n.videoListsEmpty), findsNothing);
      });

      testWidgets('a note when no list was found', (tester) async {
        when(
          () => cubit.state,
        ).thenReturn(const VideoListsState(isLoading: false));

        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.videoListsEmpty), findsOneWidget);
      });

      testWidgets('every list, without a note when the read was complete', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          VideoListsState(
            lists: [_list('a'), _list('b'), _list('c'), _list('d')],
            isLoading: false,
          ),
        );

        await tester.pumpWidget(buildSubject());

        for (final id in ['a', 'b', 'c', 'd']) {
          expect(find.text('List $id'), findsOneWidget);
        }
        expect(find.text(l10n.videoListsIncomplete), findsNothing);
      });

      testWidgets('each row with the cover video read for it', (tester) async {
        final list = _list('a');
        final cover = VideoEvent(
          id: _eventId,
          pubkey: _creator,
          createdAt: 1778000000,
          timestamp: DateTime.utc(2026),
          content: '',
          eventKind: 34236,
          addressableDTag: 'clip',
          thumbnailUrl: 'https://example.com/clip.jpg',
        );
        when(() => cubit.state).thenReturn(
          VideoListsState(
            lists: [list],
            covers: {curatedListCoverKey(list)!: cover},
            isLoading: false,
          ),
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              curatedListThumbnailFilterProvider.overrideWith(
                (_) =>
                    (_) => false,
              ),
            ],
            home: BlocProvider<VideoListsCubit>.value(
              value: cubit,
              child: const VideoListsView(videoRouteId: _eventId),
            ),
          ),
        );

        expect(
          tester
              .widget<CuratedListRow>(find.byType(CuratedListRow))
              .coverEpisode,
          same(cover),
        );
      });

      testWidgets('a note under the lists when there may be more', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          VideoListsState(
            lists: [_list('a')],
            isComplete: false,
            isLoading: false,
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('List a'), findsOneWidget);
        expect(find.text(l10n.videoListsIncomplete), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('opens the tapped list', (tester) async {
        when(() => cubit.state).thenReturn(
          VideoListsState(lists: [_list('a')], isLoading: false),
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => BlocProvider<VideoListsCubit>.value(
                value: cubit,
                child: const VideoListsView(videoRouteId: _eventId),
              ),
            ),
            GoRoute(
              path: CuratedListByAuthorScreen.path,
              builder: (_, state) => Scaffold(
                body: Text(
                  'Opened ${state.pathParameters['pubkey']}/'
                  '${state.pathParameters['listId']}',
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          testProviderScope(
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.text('List a'));
        await tester.pumpAndSettle();

        expect(find.text('Opened $_curator/a'), findsOneWidget);
      });
    });
  });
}
