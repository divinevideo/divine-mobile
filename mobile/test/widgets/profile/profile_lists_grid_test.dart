// ABOUTME: Widget tests for the owned-lists surface on the profile Lists tab
// ABOUTME: Covers both kinds of list, their states and the create button

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_shelf/series_shelf_cubit.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_gallery_kind_cubit.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/features/people_lists/view/create_people_list_page.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_form.dart';
import 'package:openvine/widgets/profile/profile_lists_grid.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../helpers/large_screen_layout.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {
  @override
  bool recoveryNeedsRepair = false;
}

class _MockPeopleListsBloc extends MockBloc<PeopleListsEvent, PeopleListsState>
    implements PeopleListsBloc {}

class _MockSeriesShelfCubit extends MockCubit<SeriesShelfState>
    implements SeriesShelfCubit {}

List<CuratedList> _fakeLists = [];
Completer<List<CuratedList>>? _videoLoad;
_MockCuratedListService? _fakeService;
bool _failInitialization = false;
int _initializationAttempts = 0;

class _FakeCuratedListsState extends CuratedListsState {
  @override
  CuratedListService? get service => _fakeService;

  @override
  Future<List<CuratedList>> build() async {
    _initializationAttempts++;
    if (_failInitialization && _initializationAttempts == 1) {
      throw Exception('local list initialization failed');
    }
    return _videoLoad == null ? _fakeLists : await _videoLoad!.future;
  }
}

CuratedList _videoList(String id, {DateTime? createdAt}) => CuratedList(
  id: id,
  name: 'Video $id',
  videoEventIds: ['a' * 64],
  createdAt: createdAt ?? DateTime(2026),
  updatedAt: DateTime(2026),
);

UserList _peopleList(String id, {DateTime? createdAt}) => UserList(
  id: id,
  name: 'People $id',
  pubkeys: ['a' * 64],
  createdAt: createdAt ?? DateTime(2026),
  updatedAt: DateTime(2026),
);

void main() {
  group(ProfileListsGrid, () {
    late _MockCuratedListService mockListService;
    late String pushedRoute;
    Object? pushedExtra;
    late _MockPeopleListsBloc peopleBloc;
    const owner =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    final personList = UserList(
      id: 'friends',
      name: 'Friends',
      pubkeys: const [],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    setUp(() {
      _fakeLists = [];
      _videoLoad = null;
      _failInitialization = false;
      _initializationAttempts = 0;
      peopleBloc = _MockPeopleListsBloc();
      when(() => peopleBloc.state).thenReturn(
        const PeopleListsState(
          status: PeopleListsStatus.ready,
          ownerPubkey: owner,
        ),
      );
      mockListService = _MockCuratedListService();
      _fakeService = mockListService;
      when(() => mockListService.myLists).thenReturn(const <CuratedList>[]);
      pushedRoute = '';
      pushedExtra = null;
    });

    Widget buildSubject({
      ThemeData? theme,
      Override? hydrationOverride,
      SeriesShelfCubit? seriesShelf,
      MockAuthService? authService,
    }) => testProviderScope(
      mockAuthService: authService,
      additionalOverrides: [
        curatedListsStateProvider.overrideWith(_FakeCuratedListsState.new),
        hydrationOverride ??
            myListsWithThumbnailsProvider.overrideWith(
              (ref) async => mockListService.myLists,
            ),
      ],
      child: BlocProvider<PeopleListsBloc>.value(
        value: peopleBloc,
        child: MaterialApp.router(
          theme: theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => AdaptiveLayoutScope(child: child!),
          routerConfig: GoRouter(
            initialLocation: '/',
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: seriesShelf == null
                      ? const ProfileListsGrid()
                      : BlocProvider<SeriesShelfCubit>.value(
                          value: seriesShelf,
                          child: const ProfileListsGrid(),
                        ),
                ),
              ),
              GoRoute(
                path: CreatePeopleListPage.path,
                builder: (_, _) {
                  pushedRoute = CreatePeopleListPage.path;
                  return const Scaffold(body: Text('create people'));
                },
              ),
              GoRoute(
                path: '/people-lists/:listId',
                builder: (_, state) {
                  pushedRoute = state.uri.path;
                  return const Scaffold(body: Text('members'));
                },
              ),
              GoRoute(
                path: '/list/:listId',
                builder: (_, state) {
                  pushedRoute = state.uri.toString();
                  pushedExtra = state.extra;
                  return const Scaffold(body: Text('video list'));
                },
              ),
            ],
          ),
        ),
      ),
    );

    final l10n = lookupAppLocalizations(const Locale('en'));

    PeopleListsState readyPeople(List<UserList> lists) => PeopleListsState(
      status: PeopleListsStatus.ready,
      ownerPubkey: owner,
      lists: lists,
    );

    final createButton = find.byWidgetPredicate(
      (widget) =>
          widget is DivineIconButton && widget.icon == DivineIconName.plus,
    );

    Finder kindIcon(DivineIconName icon) => find.descendant(
      of: find.byType(CollapsingToggle<ListsGalleryKind>),
      matching: find.byWidgetPredicate(
        (widget) => widget is DivineIcon && widget.icon == icon,
      ),
    );

    /// Waits for the cards to slide across. The loading silhouettes shimmer
    /// for ever, so this cannot settle.
    Future<void> tapKind(WidgetTester tester, DivineIconName icon) async {
      await tester.tap(kindIcon(icon));
      await tester.pump();
      await tester.pump(kTabScrollDuration * 2);
    }

    /// The tab opens on people lists.
    Future<void> showVideos(WidgetTester tester) =>
        tapKind(tester, DivineIconName.play);

    ListsGalleryKind shownKind(WidgetTester tester) => tester
        .widget<CollapsingToggle<ListsGalleryKind>>(
          find.byType(CollapsingToggle<ListsGalleryKind>),
        )
        .selected;

    group('renders', () {
      testWidgets('one create button, and how to start with no lists', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(createButton, findsOneWidget);
        expect(find.text(l10n.listCreateNewList), findsNothing);
        expect(find.text(l10n.peopleListsEmptySubtitle), findsOneWidget);
        expect(find.text(l10n.profileListsEmpty), findsNothing);

        await showVideos(tester);
        expect(createButton, findsOneWidget);
        expect(find.text(l10n.profileListsEmpty), findsOneWidget);
        expect(find.text(l10n.peopleListsEmptySubtitle), findsNothing);
      });

      testWidgets('the create button says what it does', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(
          tester.widget<DivineIconButton>(createButton).semanticLabel,
          l10n.listCreateNewList,
        );
      });

      testWidgets('one kind at a time, newest first in two columns', (
        tester,
      ) async {
        setTestWindowSize(tester, 393);
        when(() => mockListService.myLists).thenReturn([
          for (final month in [1, 3, 2])
            _videoList('$month', createdAt: DateTime(2026, month)),
        ]);
        when(() => peopleBloc.state).thenReturn(
          readyPeople([
            for (final month in [2, 1, 3])
              _peopleList('$month', createdAt: DateTime(2026, month)),
          ]),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        void expectGrid(String kind) {
          final newest = tester.getTopLeft(find.text('$kind 3'));
          final middle = tester.getTopLeft(find.text('$kind 2'));
          final oldest = tester.getTopLeft(find.text('$kind 1'));
          expect(newest.dy, middle.dy);
          expect(newest.dx, lessThan(middle.dx));
          expect(oldest.dx, newest.dx);
          expect(oldest.dy, greaterThan(newest.dy));
        }

        expectGrid('People');
        expect(find.text('Video 3'), findsNothing);

        await showVideos(tester);
        expectGrid('Video');
        expect(find.text('People 3'), findsNothing);
      });

      testWidgets('fits more cards in a row on a wide window', (tester) async {
        setTestWindowSize(tester, 1000);
        when(() => peopleBloc.state).thenReturn(
          readyPeople([
            for (final month in [5, 4, 3, 2, 1])
              _peopleList('$month', createdAt: DateTime(2026, month)),
          ]),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        // 968 pt between the margins crosses two breakpoints: 4 columns.
        final lefts = [
          for (final month in [5, 4, 3, 2, 1])
            tester.getTopLeft(find.text('People $month')),
        ];
        final firstRow = lefts.take(4);
        expect(firstRow.map((left) => left.dy).toSet(), hasLength(1));
        for (var column = 1; column < 4; column++) {
          expect(lefts[column - 1].dx, lessThan(lefts[column].dx));
        }
        // The fifth list starts the next row, under the first.
        expect(lefts[4].dy, greaterThan(lefts[0].dy));
        expect(lefts[4].dx, lefts[0].dx);
      });

      testWidgets('keeps an owned list visible before it has any videos', (
        tester,
      ) async {
        when(() => mockListService.myLists).thenReturn([
          _videoList('empty').copyWith(videoEventIds: const []),
        ]);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await showVideos(tester);

        expect(find.text('Video empty'), findsOneWidget);
        expect(find.byType(DivineListThumbnail), findsOneWidget);
      });

      testWidgets('observes newly created owned lists from the app bloc', (
        tester,
      ) async {
        final states = StreamController<PeopleListsState>();
        addTearDown(states.close);
        whenListen(
          peopleBloc,
          states.stream,
          initialState: readyPeople(const []),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        expect(find.text('Friends'), findsNothing);
        states.add(readyPeople([personList]));
        await tester.pumpAndSettle();
        expect(find.text('Friends'), findsOneWidget);
      });

      for (final light in [false, true]) {
        testWidgets(
          'renders the gallery in ${light ? 'light' : 'dark'} theme',
          (tester) async {
            when(() => mockListService.myLists).thenReturn([_videoList('a')]);
            when(() => peopleBloc.state).thenReturn(readyPeople([personList]));
            await tester.pumpWidget(
              buildSubject(
                theme: light ? VineTheme.lightTheme : VineTheme.theme,
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Friends'), findsOneWidget);
            await showVideos(tester);
            expect(find.text('Video a'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    });

    group('loading and failure', () {
      testWidgets('video lists load under their own silhouettes', (
        tester,
      ) async {
        _videoLoad = Completer();
        when(() => peopleBloc.state).thenReturn(readyPeople([personList]));
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.text('Friends'), findsOneWidget);
        expect(find.byType(DivineListThumbnailSkeleton), findsNothing);

        await showVideos(tester);
        expect(find.byType(DivineListThumbnailSkeleton), findsWidgets);
        expect(find.text(l10n.profileListsEmpty), findsNothing);

        _videoLoad!.complete([]);
        await tester.pumpAndSettle();
        expect(find.byType(DivineListThumbnailSkeleton), findsNothing);
        expect(find.text(l10n.profileListsEmpty), findsOneWidget);
      });

      testWidgets('people lists load under their own silhouettes', (
        tester,
      ) async {
        when(() => mockListService.myLists).thenReturn([_videoList('a')]);
        when(() => peopleBloc.state).thenReturn(
          const PeopleListsState(
            status: PeopleListsStatus.loading,
            ownerPubkey: owner,
            ownerReadStatus: PeopleListsOwnerReadStatus.pending,
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();
        await tester.pump();

        expect(find.byType(DivineListThumbnailSkeleton), findsWidgets);
        expect(find.text(l10n.peopleListsEmptySubtitle), findsNothing);

        await showVideos(tester);
        expect(find.text('Video a'), findsOneWidget);
        expect(find.byType(DivineListThumbnailSkeleton), findsNothing);
      });

      testWidgets('people read failure stays hidden behind loaded lists', (
        tester,
      ) async {
        // A slow relay fails the strict owner read even though the lists
        // came back; the gallery shows them without an error.
        when(() => peopleBloc.state).thenReturn(
          PeopleListsState(
            status: PeopleListsStatus.ready,
            ownerPubkey: owner,
            lists: [personList],
            ownerReadStatus: PeopleListsOwnerReadStatus.failed,
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        expect(find.text('Friends'), findsOneWidget);
        expect(find.text(l10n.listErrorLoading), findsNothing);
        expect(find.text(l10n.searchTryAgain), findsNothing);
      });

      testWidgets('people read failure with no lists offers retry', (
        tester,
      ) async {
        when(() => peopleBloc.state).thenReturn(
          const PeopleListsState(
            status: PeopleListsStatus.ready,
            ownerPubkey: owner,
            ownerReadStatus: PeopleListsOwnerReadStatus.failed,
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        expect(find.text(l10n.listErrorLoading), findsOneWidget);
        expect(find.text(l10n.peopleListsEmptySubtitle), findsNothing);
        await tester.tap(find.text(l10n.searchTryAgain));
        verify(
          () => peopleBloc.add(const PeopleListsOwnerSyncRequested()),
        ).called(1);
      });

      testWidgets('video failure leaves the people lists alone', (
        tester,
      ) async {
        _videoLoad = Completer();
        when(() => peopleBloc.state).thenReturn(readyPeople([personList]));
        await tester.pumpWidget(buildSubject());
        _videoLoad!.completeError(StateError('unavailable'));
        await tester.pumpAndSettle();
        expect(find.text(l10n.searchTryAgain), findsNothing);

        await showVideos(tester);
        expect(find.text(l10n.searchTryAgain), findsOneWidget);
        expect(find.text(l10n.profileListsEmpty), findsNothing);

        await tapKind(tester, DivineIconName.users);
        await tester.tap(find.text('Friends'));
        await tester.pumpAndSettle();
        expect(pushedRoute, '/people-lists/friends');
      });

      testWidgets('initialization failure offers retry before video lists', (
        tester,
      ) async {
        _failInitialization = true;
        _fakeLists = [_videoList('retry-list')];
        when(() => mockListService.myLists).thenReturn(_fakeLists);
        when(() => peopleBloc.state).thenReturn(readyPeople([personList]));
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await showVideos(tester);
        expect(find.text(l10n.listErrorLoading), findsOneWidget);
        expect(find.text('Video retry-list'), findsNothing);
        expect(createButton, findsOneWidget);

        await tester.tap(find.text(l10n.searchTryAgain));
        await tester.pumpAndSettle();
        expect(_initializationAttempts, 2);
        expect(find.text(l10n.listErrorLoading), findsNothing);
        expect(find.text('Video retry-list'), findsOneWidget);
      });
    });

    group('create list', () {
      testWidgets('offers both list types without a selection', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(createButton);
        await tester.pumpAndSettle();

        expect(find.text(l10n.listTypeSheetTitle), findsOneWidget);
        expect(find.text(l10n.listTypeVideoList), findsOneWidget);
        expect(find.text(l10n.listTypePeopleList), findsOneWidget);
        final icons = tester
            .widgetList<DivineIcon>(find.byType(DivineIcon))
            .map((icon) => icon.icon);
        expect(icons, containsAll([DivineIconName.play, DivineIconName.users]));
        expect(icons, isNot(contains(DivineIconName.check)));
      });

      testWidgets('video list opens the create sheet', (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(createButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.listTypeVideoList));
        await tester.pumpAndSettle();

        expect(find.byType(ListInfoForm), findsOneWidget);
        expect(pushedRoute, isEmpty);
      });

      testWidgets('shows the kind of list being created', (tester) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        expect(shownKind(tester), ListsGalleryKind.people);

        await tester.tap(createButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.listTypeVideoList));
        await tester.pumpAndSettle();

        expect(shownKind(tester), ListsGalleryKind.videos);
      });

      testWidgets('shows people lists when one is being created', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await showVideos(tester);
        expect(shownKind(tester), ListsGalleryKind.videos);

        await tester.tap(createButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.listTypePeopleList));
        await tester.pumpAndSettle();

        expect(pushedRoute, CreatePeopleListPage.path);
        // The create page covers the tab, which stays built beneath it.
        expect(
          tester
              .widget<CollapsingToggle<ListsGalleryKind>>(
                find.byType(
                  CollapsingToggle<ListsGalleryKind>,
                  skipOffstage: false,
                ),
              )
              .selected,
          ListsGalleryKind.people,
        );
      });

      testWidgets('people list opens the create page', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(createButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.listTypePeopleList));
        await tester.pumpAndSettle();

        expect(pushedRoute, CreatePeopleListPage.path);
        expect(find.byType(ListInfoForm), findsNothing);
      });

      testWidgets('without people lists it opens the video sheet directly', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        when(() => peopleBloc.state).thenReturn(const PeopleListsState());
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(createButton);
        await tester.pumpAndSettle();

        expect(find.text(l10n.listTypeSheetTitle), findsNothing);
        expect(find.byType(ListInfoForm), findsOneWidget);
      });

      testWidgets('video recovery skips straight to the people page', (
        tester,
      ) async {
        mockListService.recoveryNeedsRepair = true;
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        final notice = find.text(l10n.listRecoveryReadOnly).hitTestable();
        expect(notice, findsOneWidget);
        await showVideos(tester);
        await tester.pumpAndSettle();
        expect(notice, findsOneWidget);

        await tester.tap(createButton);
        await tester.pumpAndSettle();

        expect(find.text(l10n.listTypeSheetTitle), findsNothing);
        expect(pushedRoute, CreatePeopleListPage.path);
        expect(find.byType(ListInfoForm), findsNothing);
      });

      testWidgets('video recovery without people lists disables creation', (
        tester,
      ) async {
        mockListService.recoveryNeedsRepair = true;
        when(() => peopleBloc.state).thenReturn(const PeopleListsState());
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(tester.widget<DivineIconButton>(createButton).onPressed, isNull);
      });

      testWidgets('refreshes the recovery notice after service changes', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await showVideos(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ProfileListsGrid)),
        );
        mockListService.recoveryNeedsRepair = true;
        container.invalidate(curatedListsStateProvider);
        await tester.pumpAndSettle();
        expect(find.text(l10n.listRecoveryReadOnly), findsOneWidget);

        mockListService.recoveryNeedsRepair = false;
        container.invalidate(curatedListsStateProvider);
        await tester.pumpAndSettle();
        expect(find.text(l10n.listRecoveryReadOnly), findsNothing);

        await tester.tap(createButton);
        await tester.pumpAndSettle();
        expect(find.text(l10n.listTypeVideoList), findsOneWidget);
      });
    });

    group('account switch', () {
      testWidgets('each signed-in account keeps the kind it chose', (
        tester,
      ) async {
        final viewerA = testPubkeyFromSeed(1);
        final viewerB = testPubkeyFromSeed(2);
        var viewer = viewerA;
        final authStates = StreamController<AuthState>.broadcast();
        addTearDown(authStates.close);
        final authService = createMockAuthService(
          authState: AuthState.authenticated,
          currentPublicKeyHex: viewerA,
        );
        when(() => authService.currentPublicKeyHex).thenAnswer((_) => viewer);
        when(
          () => authService.authStateStream,
        ).thenAnswer((_) => authStates.stream);

        // The tab stays on screen while the account changes underneath it.
        Future<void> switchTo(String next) async {
          viewer = next;
          authStates.add(AuthState.authenticating);
          await tester.pump();
          authStates.add(AuthState.authenticated);
          await tester.pumpAndSettle();
        }

        await tester.pumpWidget(buildSubject(authService: authService));
        await tester.pumpAndSettle();
        await showVideos(tester);
        expect(shownKind(tester), ListsGalleryKind.videos);

        await switchTo(viewerB);
        expect(shownKind(tester), ListsGalleryKind.people);

        await switchTo(viewerA);
        expect(shownKind(tester), ListsGalleryKind.videos);
      });
    });

    group('navigation', () {
      testWidgets('opens the list detail when a video card is tapped', (
        tester,
      ) async {
        when(() => mockListService.myLists).thenReturn([_videoList('skate')]);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await showVideos(tester);

        await tester.tap(find.text('Video skate'));
        await tester.pumpAndSettle();

        expect(pushedRoute, equals('/list/skate'));
        expect(
          pushedExtra,
          isA<CuratedListRouteExtra>().having(
            (extra) => extra.listName,
            'listName',
            'Video skate',
          ),
        );
      });

      testWidgets('video recovery still opens owned video lists', (
        tester,
      ) async {
        mockListService.recoveryNeedsRepair = true;
        when(() => mockListService.myLists).thenReturn([_videoList('skate')]);
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await showVideos(tester);

        await tester.tap(find.text('Video skate'));
        await tester.pumpAndSettle();
        expect(pushedRoute, '/list/skate');
      });

      testWidgets('opens the members view when a people card is tapped', (
        tester,
      ) async {
        when(
          () => peopleBloc.state,
        ).thenReturn(readyPeople([_peopleList('crew')]));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.text('People crew'));
        await tester.pumpAndSettle();

        // Own list: no owner query param, so the members screen selects it
        // from the owner-scoped bloc.
        expect(pushedRoute, equals('/people-lists/crew'));
      });
    });

    group('series shelf', () {
      final series = _videoList('road-trip').copyWith(
        name: 'Road trip',
        pubkey: 'a' * 64,
        preservedTags: [
          ['series', 'true'],
        ],
      );

      testWidgets('leaves out the series the shelf above shows', (
        tester,
      ) async {
        when(
          () => mockListService.myLists,
        ).thenReturn([_videoList('plain'), series]);
        final shelf = _MockSeriesShelfCubit();
        when(() => shelf.state).thenReturn(
          SeriesShelfState(
            status: SeriesShelfStatus.loaded,
            series: [SeriesShelfSeries(list: series)],
          ),
        );
        await tester.pumpWidget(buildSubject(seriesShelf: shelf));
        await tester.pumpAndSettle();
        await showVideos(tester);

        expect(find.text('Video plain'), findsOneWidget);
        expect(find.text('Road trip'), findsNothing);
      });

      testWidgets('keeps a series the shelf could not read', (tester) async {
        when(
          () => mockListService.myLists,
        ).thenReturn([_videoList('plain'), series]);
        final shelf = _MockSeriesShelfCubit();
        when(
          () => shelf.state,
        ).thenReturn(const SeriesShelfState(status: SeriesShelfStatus.failure));
        await tester.pumpWidget(buildSubject(seriesShelf: shelf));
        await tester.pumpAndSettle();
        await showVideos(tester);

        expect(find.text('Video plain'), findsOneWidget);
        expect(find.text('Road trip'), findsOneWidget);
      });
    });

    group('list membership vs thumbnail hydration', () {
      testWidgets('keeps thumbnails on their author-qualified card', (
        tester,
      ) async {
        final first = _videoList('my_vine_list').copyWith(
          pubkey: 'a' * 64,
          name: 'First owner',
        );
        final second = first.copyWith(pubkey: 'b' * 64, name: 'Second owner');
        final hydrated = [
          first.copyWith(thumbnailUrls: ['https://example.com/first.jpg']),
          second.copyWith(thumbnailUrls: ['https://example.com/second.jpg']),
        ];
        _fakeLists = [first, second];
        when(() => mockListService.myLists).thenReturn(_fakeLists);
        await tester.pumpWidget(
          buildSubject(
            hydrationOverride: myListsWithThumbnailsProvider.overrideWith(
              (ref) async => hydrated,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        await showVideos(tester);
        for (final (name, url) in [
          ('First owner', 'https://example.com/first.jpg'),
          ('Second owner', 'https://example.com/second.jpg'),
        ]) {
          final card = find.ancestor(
            of: find.text(name),
            matching: find.byType(DivineListThumbnail),
          );
          final image = find.descendant(
            of: card,
            matching: find.byType(PassiveAuthThumbnailImage),
          );
          expect(tester.widget<PassiveAuthThumbnailImage>(image).url, url);
        }
      });

      testWidgets(
        'retires cached and durable thumbnails during policy reload',
        (
          tester,
        ) async {
          final list = _videoList('my_vine_list').copyWith(
            pubkey: 'a' * 64,
            thumbnailUrls: ['https://example.com/unfiltered.jpg'],
          );
          _fakeLists = [list];
          when(() => mockListService.myLists).thenReturn(_fakeLists);
          var pass = 0;
          final reload = Completer<List<CuratedList>>();
          await tester.pumpWidget(
            buildSubject(
              hydrationOverride: myListsWithThumbnailsProvider.overrideWith((
                ref,
              ) {
                if (pass++ == 0) {
                  return Future.value([
                    list.copyWith(
                      thumbnailUrls: ['https://example.com/safe.jpg'],
                    ),
                  ]);
                }
                return reload.future;
              }),
            ),
          );
          await tester.pump();
          await tester.pump();
          await showVideos(tester);
          expect(find.byType(PassiveAuthThumbnailImage), findsOneWidget);
          ProviderScope.containerOf(
            tester.element(find.byType(ProfileListsGrid)),
          ).invalidate(myListsWithThumbnailsProvider);
          await tester.pump();
          expect(find.byType(PassiveAuthThumbnailImage), findsNothing);
          reload.complete([]);
          await tester.pump();
          await tester.pump();
          expect(find.byType(PassiveAuthThumbnailImage), findsNothing);
        },
      );

      testWidgets('never carries the previous account images through reload', (
        tester,
      ) async {
        final outgoing = _videoList('my_vine_list').copyWith(pubkey: 'a' * 64);
        final incoming = outgoing.copyWith(
          pubkey: 'b' * 64,
          name: 'Incoming owner',
          thumbnailUrls: ['https://example.com/incoming-unfiltered.jpg'],
        );
        _fakeLists = [outgoing];
        when(() => mockListService.myLists).thenAnswer((_) => _fakeLists);
        var pass = 0;
        final reload = Completer<List<CuratedList>>();
        await tester.pumpWidget(
          buildSubject(
            hydrationOverride: myListsWithThumbnailsProvider.overrideWith((
              ref,
            ) async {
              await ref.watch(curatedListsStateProvider.future);
              if (pass++ == 0) {
                return [
                  outgoing.copyWith(
                    thumbnailUrls: ['https://example.com/outgoing-safe.jpg'],
                  ),
                ];
              }
              return reload.future;
            }),
          ),
        );
        await tester.pump();
        await tester.pump();
        await showVideos(tester);
        expect(find.byType(PassiveAuthThumbnailImage), findsOneWidget);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ProfileListsGrid)),
        );
        _fakeLists = [incoming];
        container.invalidate(curatedListsStateProvider);
        await tester.pump();
        await tester.pump();
        expect(find.text('Incoming owner'), findsOneWidget);
        expect(container.read(myListsWithThumbnailsProvider).isLoading, isTrue);
        expect(find.byType(PassiveAuthThumbnailImage), findsNothing);
        reload.complete([
          incoming.copyWith(
            thumbnailUrls: ['https://example.com/incoming-safe.jpg'],
          ),
        ]);
        await tester.pump();
        await tester.pump();
        expect(
          tester
              .widget<PassiveAuthThumbnailImage>(
                find.byType(PassiveAuthThumbnailImage),
              )
              .url,
          'https://example.com/incoming-safe.jpg',
        );
      });

      testWidgets('does not fall back to durable thumbnails after a failure', (
        tester,
      ) async {
        _fakeLists = [
          _videoList('list').copyWith(
            thumbnailUrls: ['https://example.com/unfiltered.jpg'],
          ),
        ];
        when(() => mockListService.myLists).thenReturn(_fakeLists);
        await tester.pumpWidget(
          buildSubject(
            hydrationOverride: myListsWithThumbnailsProvider.overrideWith(
              (ref) async => throw StateError('Hydration failed'),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        await showVideos(tester);
        expect(find.text('Video list'), findsOneWidget);
        expect(find.byType(PassiveAuthThumbnailImage), findsNothing);
        expect(
          tester
              .widget<DivineListThumbnail>(find.byType(DivineListThumbnail))
              .thumbnailsPending,
          isFalse,
        );
      });

      testWidgets('cards shimmer their fans until the resolver first returns', (
        tester,
      ) async {
        _fakeLists = [_videoList('a')];
        when(() => mockListService.myLists).thenReturn([_videoList('a')]);
        final neverResolves = Completer<List<CuratedList>>();

        await tester.pumpWidget(
          testProviderScope(
            additionalOverrides: [
              curatedListsStateProvider.overrideWith(
                _FakeCuratedListsState.new,
              ),
              myListsWithThumbnailsProvider.overrideWith(
                (ref) => neverResolves.future,
              ),
            ],
            child: BlocProvider<PeopleListsBloc>.value(
              value: peopleBloc,
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(body: ProfileListsGrid()),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        await showVideos(tester);

        final card = tester.widget<DivineListThumbnail>(
          find.byType(DivineListThumbnail),
        );
        expect(card.thumbnailsPending, isTrue);
      });

      testWidgets('renders a list the resolver has not caught up with', (
        tester,
      ) async {
        _fakeLists = [_videoList('a')];
        when(() => mockListService.myLists).thenReturn([_videoList('a')]);

        // Faithful to the real provider: depends on curatedListsStateProvider,
        // then awaits the resolver. The second pass is held open so the
        // recompute window is observable.
        var pass = 0;
        final slowResolve = Completer<void>();

        await tester.pumpWidget(
          testProviderScope(
            additionalOverrides: [
              curatedListsStateProvider.overrideWith(
                _FakeCuratedListsState.new,
              ),
              myListsWithThumbnailsProvider.overrideWith((ref) async {
                await ref.watch(curatedListsStateProvider.future);
                final lists = mockListService.myLists;
                if (lists.isEmpty) return lists;
                if (pass++ > 0) await slowResolve.future;
                return lists;
              }),
            ],
            child: BlocProvider<PeopleListsBloc>.value(
              value: peopleBloc,
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(body: ProfileListsGrid()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await showVideos(tester);
        expect(find.text('Video a'), findsOneWidget);

        // The user creates a list: the service gains it and notifies, so
        // curatedListsStateProvider re-emits and the resolver restarts.
        _fakeLists = [_videoList('a'), _videoList('b')];
        when(
          () => mockListService.myLists,
        ).thenReturn([_videoList('a'), _videoList('b')]);
        ProviderScope.containerOf(
          tester.element(find.byType(ProfileListsGrid)),
        ).invalidate(curatedListsStateProvider);
        await tester.pump();
        await tester.pump();

        expect(find.text('Video a'), findsOneWidget);
        expect(
          find.text('Video b'),
          findsOneWidget,
          reason:
              'a just-created list must not wait for every other list to '
              'resolve its thumbnails',
        );

        slowResolve.complete();
        await tester.pumpAndSettle();
      });
    });
  });
}
