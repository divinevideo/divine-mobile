// ABOUTME: Widget tests for CreateListAction.
// ABOUTME: Covers the chooser, where each type leads, and what is offered.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/create_list_action.dart';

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

    setUp(() {
      goRouter = MockGoRouter();
      when(
        () => goRouter.push<void>(any(), extra: any(named: 'extra')),
      ).thenAnswer((_) async {});
    });

    Widget buildSubject({
      bool videoAvailable = true,
      bool peopleAvailable = true,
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
          home: MockGoRouterProvider(
            goRouter: goRouter,
            child: BlocProvider<PeopleListsBloc>.value(
              value: bloc,
              child: Scaffold(
                body: CreateListAction(
                  builder: (context, onCreate) => TextButton(
                    onPressed: onCreate,
                    child: const Text('create'),
                  ),
                ),
              ),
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
