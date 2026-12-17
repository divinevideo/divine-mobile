// ABOUTME: Widget tests for CreateListAction.
// ABOUTME: Covers the chooser, where each type leads, and what is offered.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/lists_gallery_kind.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/create_list_action.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_form.dart';

import '../helpers/go_router.dart';
import '../helpers/test_provider_overrides.dart';

class _MockPeopleListsBloc extends MockBloc<PeopleListsEvent, PeopleListsState>
    implements PeopleListsBloc {}

class _MockCuratedListService extends Mock implements CuratedListService {}

class _FakeCuratedListsState extends CuratedListsState {
  _FakeCuratedListsState(this._service);

  final CuratedListService _service;

  @override
  CuratedListService get service => _service;

  @override
  Future<List<CuratedList>> build() async => const [];
}

void main() {
  group(CreateListAction, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late MockGoRouter goRouter;
    var pushes = 0;

    setUp(() {
      goRouter = MockGoRouter();
      pushes = 0;
      when(
        () => goRouter.push<void>(any(), extra: any(named: 'extra')),
      ).thenAnswer((_) async => pushes++);
    });

    Widget buildSubject({
      bool videoAvailable = true,
      bool peopleAvailable = true,
      ValueListenable<bool>? shown,
      ValueChanged<ListsGalleryKind>? onCreate,
    }) {
      final service = _MockCuratedListService();
      when(() => service.recoveryNeedsRepair).thenReturn(!videoAvailable);
      final bloc = _MockPeopleListsBloc();
      whenListen(
        bloc,
        const Stream<PeopleListsState>.empty(),
        initialState: peopleAvailable
            ? PeopleListsState(
                status: PeopleListsStatus.ready,
                ownerPubkey: 'a' * 64,
              )
            : const PeopleListsState(),
      );
      return ProviderScope(
        overrides: [
          ...getStandardTestOverrides(),
          curatedListsStateProvider.overrideWith(
            () => _FakeCuratedListsState(service),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // Above the navigator, where the app's router is.
          builder: (context, child) => MockGoRouterProvider(
            goRouter: goRouter,
            child: BlocProvider<PeopleListsBloc>.value(
              value: bloc,
              child: child,
            ),
          ),
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: shown ?? ValueNotifier(true),
              builder: (context, isShown, _) => isShown
                  ? CreateListAction(
                      onCreate: onCreate,
                      builder: (context, startCreate) => TextButton(
                        onPressed: startCreate,
                        child: const Text('create'),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      );
    }

    Future<void> tapCreate(WidgetTester tester) async {
      await tester.tap(find.text('create'));
      await tester.pumpAndSettle();
    }

    group('interactions', () {
      testWidgets('asks which type to create', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tapCreate(tester);

        expect(find.text(l10n.listTypeSheetTitle), findsOneWidget);
        expect(find.text(l10n.listTypeVideoList), findsOneWidget);
        expect(find.text(l10n.listTypePeopleList), findsOneWidget);
      });

      testWidgets('opens the details form for a video list', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tapCreate(tester);

        await tester.tap(find.text(l10n.listTypeVideoList));
        await tester.pumpAndSettle();

        expect(find.text(l10n.listTypeSheetTitle), findsNothing);
        expect(find.byType(TextField), findsWidgets);
      });

      testWidgets('opens the create page for a people list', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tapCreate(tester);

        await tester.tap(find.text(l10n.listTypePeopleList));
        await tester.pumpAndSettle();

        final pushed = verify(
          () => goRouter.push<void>(
            captureAny(),
            extra: any(named: 'extra'),
          ),
        ).captured;
        expect(pushed, [RoutePaths.createPeopleList]);
      });

      for (final (choice, kind) in [
        (l10n.listTypeVideoList, ListsGalleryKind.videos),
        (l10n.listTypePeopleList, ListsGalleryKind.people),
      ]) {
        testWidgets('reports a ${kind.name} list before its form opens', (
          tester,
        ) async {
          final created = <(ListsGalleryKind, bool)>[];
          await tester.pumpWidget(
            buildSubject(
              // Neither form is open yet: no sheet, and no page pushed.
              onCreate: (kind) => created.add((
                kind,
                find.byType(ListInfoForm).evaluate().isEmpty && pushes == 0,
              )),
            ),
          );
          await tapCreate(tester);

          await tester.tap(find.text(choice));
          await tester.pumpAndSettle();

          expect(created, [(kind, true)]);
        });
      }

      testWidgets('reports nothing when the question is dismissed', (
        tester,
      ) async {
        final created = <ListsGalleryKind>[];
        await tester.pumpWidget(buildSubject(onCreate: created.add));
        await tapCreate(tester);
        expect(find.text(l10n.listTypeSheetTitle), findsOneWidget);

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(find.text(l10n.listTypeSheetTitle), findsNothing);
        expect(created, isEmpty);
      });

      testWidgets('still opens the people form when the button is gone', (
        tester,
      ) async {
        final shown = ValueNotifier(true);
        addTearDown(shown.dispose);
        await tester.pumpWidget(buildSubject(shown: shown));
        await tapCreate(tester);
        shown.value = false;
        await tester.pump();
        expect(find.byType(CreateListAction), findsNothing);

        await tester.tap(find.text(l10n.listTypePeopleList));
        await tester.pumpAndSettle();

        verify(
          () => goRouter.push<void>(
            RoutePaths.createPeopleList,
            extra: any(named: 'extra'),
          ),
        ).called(1);
      });

      testWidgets(
        'opens the video form after the button disappears and keeps an '
        'existing playback pause when the form closes',
        (tester) async {
          final shown = ValueNotifier(true);
          addTearDown(shown.dispose);
          await tester.pumpWidget(buildSubject(shown: shown));
          final container = ProviderScope.containerOf(
            tester.element(find.byType(CreateListAction)),
          );
          final otherPage = Object();
          final overlays = container.read(overlayVisibilityProvider.notifier);
          overlays.setPageOpenForOwner(otherPage, isOpen: true);

          await tapCreate(tester);
          shown.value = false;
          await tester.pump();
          expect(find.byType(CreateListAction), findsNothing);

          await tester.tap(find.text(l10n.listTypeVideoList));
          await tester.pumpAndSettle();

          final form = find.byType(ListInfoForm);
          expect(form, findsOneWidget);
          final whileOpen = container.read(overlayVisibilityProvider);
          expect(whileOpen.isBottomSheetOpen, isTrue);
          expect(whileOpen.isPageOpen, isTrue);

          Navigator.of(tester.element(form)).pop();
          await tester.pumpAndSettle();

          expect(form, findsNothing);
          final afterClose = container.read(overlayVisibilityProvider);
          expect(afterClose.isBottomSheetOpen, isFalse);
          expect(afterClose.isPageOpen, isTrue);
          overlays.setPageOpenForOwner(otherPage, isOpen: false);
          expect(
            container.read(overlayVisibilityProvider).hasVisibleOverlay,
            isFalse,
          );
        },
      );

      testWidgets('skips the question when only one type is available', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(peopleAvailable: false));
        await tapCreate(tester);

        expect(find.text(l10n.listTypeSheetTitle), findsNothing);
        expect(find.byType(TextField), findsWidgets);
      });

      testWidgets('is disabled when no type is available', (tester) async {
        await tester.pumpWidget(
          buildSubject(videoAvailable: false, peopleAvailable: false),
        );

        final button = tester.widget<TextButton>(find.byType(TextButton));
        expect(button.onPressed, isNull);
      });
    });
  });
}
