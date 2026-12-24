// ABOUTME: Library series creation, discovery of the guide and episode actions.
// ABOUTME: Uses real creation and guide routes and synthetic account lists.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show CuratedList;
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/library_routes.dart';
import 'package:openvine/screens/series/new_series_screen.dart';
import 'package:openvine/screens/series/series_guide_screen.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/library/series_tab.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_fields.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _Service extends Mock implements CuratedListService {}

class _Lists extends CuratedListsState {
  _Lists(this.service);

  @override
  final CuratedListService service;

  @override
  Future<List<CuratedList>> build() async => service.myLists;
}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final owner = testPubkeyFromSeed(1);
  CuratedList series(
    String name, {
    String? author,
    bool isPublic = true,
    bool ordinary = false,
    int count = 0,
  }) => CuratedList(
    id: name,
    name: name,
    pubkey: author ?? owner,
    isPublic: isPublic,
    videoEventIds: [for (var i = 0; i < count; i++) '34236:$owner:ep-$i'],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    preservedTags: ordinary
        ? const []
        : const [
            ['series', 'true'],
          ],
  );

  Future<GoRouter> pump(
    WidgetTester tester, {
    List<CuratedList> lists = const [],
    CreateSeriesForPublish? create,
    bool canPost = true,
    bool signedIn = true,
    String initial = RoutePaths.root,
  }) async {
    await tester.binding.setSurfaceSize(const Size(375, 812));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final service = _Service();
    when(() => service.isCurrentSession).thenReturn(true);
    when(() => service.myLists).thenReturn(lists);
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: RoutePaths.root,
          builder: (_, _) => const Scaffold(body: SeriesTab()),
        ),
        ...libraryRoutes(),
        for (final path in [
          RoutePaths.seriesManageEpisodes,
          RoutePaths.seriesAddEpisodes,
        ])
          GoRoute(
            path: path,
            builder: (_, state) =>
                Scaffold(body: Text(state.pathParameters['listId']!)),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testProviderScope(
        mockAuthService: createMockAuthService(
          currentPublicKeyHex: signedIn ? owner : null,
        ),
        additionalOverrides: [
          curatedListsStateProvider.overrideWith(() => _Lists(service)),
          myListsWithThumbnailsProvider.overrideWith((ref) async => lists),
          isFeatureEnabledProvider(FeatureFlag.manageSeriesEpisodes)
              .overrideWithValue(true),
          canPostIntoSeriesProvider.overrideWithValue(canPost),
          createSeriesForPublishProvider.overrideWithValue(create),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  group(SeriesTab, () {
    testWidgets(
      'signed-out users can learn how series work without seeing cached lists',
      (tester) async {
        await pump(tester, signedIn: false, lists: [series('Every morning')]);
        expect(find.text(en.librarySeriesSignIn), findsOneWidget);
        expect(find.text(en.librarySeriesGuideTitle), findsOneWidget);
        expect(find.text('Every morning'), findsNothing);
        expect(find.text(en.videoSeriesNewSeries), findsNothing);
      },
    );

    testWidgets(
      'opens the guide from an empty library and explains visibility, drafts, moves and removal',
      (tester) async {
        final router = await pump(tester);
        expect(find.text(en.seriesShelfEmpty), findsOneWidget);
        await tester.tap(find.text(en.librarySeriesGuideTitle));
        await tester.pumpAndSettle();
        expect(find.byType(SeriesGuideScreen), findsOneWidget);
        for (final message in [
          en.librarySeriesVisibility,
          en.librarySeriesAddHelp,
          en.librarySeriesPostHelp,
          en.librarySeriesOrderHelp,
          en.librarySeriesManageHelp,
        ]) {
          await tester.scrollUntilVisible(
            find.textContaining(message),
            120,
            scrollable: find
                .descendant(
                  of: find.byType(SeriesGuideScreen),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          expect(find.textContaining(message), findsOneWidget);
        }
        router.pop();
        await tester.pumpAndSettle();
        expect(find.text(en.videoSeriesNewSeries), findsOneWidget);
      },
    );

    testWidgets(
      'shows only owned series and offers additions even before the first episode',
      (tester) async {
        await pump(
          tester,
          lists: [
            series('Kitchen experiments'),
            series('Other creator', author: testPubkeyFromSeed(2)),
            series('Saved videos', ordinary: true),
            series('Kept private', isPublic: false),
          ],
        );
        expect(find.text('Kitchen experiments'), findsOneWidget);
        expect(find.text('Other creator'), findsNothing);
        expect(find.text('Saved videos'), findsNothing);
        expect(find.text(en.listVisibilityPrivate), findsOneWidget);
        expect(find.text(en.seriesAddEpisodesAction), findsOneWidget);
        expect(find.text(en.librarySeriesAddDrafts), findsOneWidget);
        expect(find.text(en.listManageButton), findsNothing);
      },
    );

    testWidgets(
      'opens the selected series picker and editor and reports successful changes',
      (tester) async {
        final router = await pump(
          tester,
          lists: [series('weekends', count: 2)],
        );
        await tester.tap(find.text(en.seriesAddEpisodesAction));
        await tester.pumpAndSettle();
        expect(
          router.state.uri.path,
          RoutePaths.seriesAddEpisodesFor(pubkey: owner, listId: 'weekends'),
        );
        router.pop(2);
        await tester.pumpAndSettle();
        expect(find.text(en.seriesAddEpisodesSuccess(2)), findsOneWidget);
        ScaffoldMessenger.of(
          tester.element(find.byType(SeriesTab)),
        ).removeCurrentSnackBar();
        await tester.pumpAndSettle();
        await tester.tap(find.text(en.listManageButton));
        await tester.pumpAndSettle();
        expect(
          router.state.uri.path,
          RoutePaths.seriesManageEpisodesFor(pubkey: owner, listId: 'weekends'),
        );
        router.pop(true);
        await tester.pumpAndSettle();
        expect(find.text(en.seriesManageEpisodesSuccess), findsOneWidget);
      },
    );

    testWidgets(
      'creates a named series without a video and keeps input on failure',
      (tester) async {
        final attempts = <NewVideoSeries>[];
        final pending = Completer<ExistingVideoSeries?>();
        await pump(
          tester,
          create: (request) async {
            attempts.add(request);
            if (attempts.length == 1) return null;
            return pending.future;
          },
        );
        await tester.tap(find.text(en.videoSeriesNewSeries));
        await tester.pumpAndSettle();
        expect(find.text(en.librarySeriesVisibility), findsOneWidget);
        final button = find.widgetWithText(DivineButton, en.listCreate);
        expect(tester.widget<DivineButton>(button).onPressed, isNull);
        await tester.enterText(
          find.byType(EditableText).first,
          '  Every morning  ',
        );
        await tester.enterText(
          find.descendant(
            of: find.byType(ListDescriptionField),
            matching: find.byType(EditableText),
          ),
          'Daily loops',
        );
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.text(en.videoSeriesNotCreated), findsOneWidget);
        expect(
          attempts.single,
          const NewVideoSeries(
            name: 'Every morning',
            description: 'Daily loops',
          ),
        );
        await tester.tap(button);
        await tester.pump();
        expect(attempts, hasLength(2));
        expect(attempts.first, attempts.last);
        expect(find.byType(NewSeriesScreen), findsOneWidget);
        pending.complete(ExistingVideoSeries('30005:$owner:morning'));
        await tester.pumpAndSettle();
        expect(find.byType(NewSeriesScreen), findsNothing);
        expect(find.byType(SeriesTab), findsOneWidget);
      },
    );

    testWidgets(
      'a direct link cannot create a series when posting is disabled',
      (tester) async {
        await pump(
          tester,
          initial: RoutePaths.libraryNewSeries,
          canPost: false,
        );
        expect(find.byType(NewSeriesScreen), findsOneWidget);
        expect(find.byType(EditableText), findsNothing);
        expect(find.text(en.listCreate), findsNothing);
      },
    );
  });
}
