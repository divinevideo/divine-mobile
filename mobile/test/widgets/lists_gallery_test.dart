// ABOUTME: Widget tests for the parts of ListsGallery its two users share.
// ABOUTME: Covers where a gallery page may be built and which scroll it joins.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_gallery_kind_cubit.dart';
import 'package:openvine/features/people_lists/bloc/people_lists_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/lists_gallery.dart';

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
  group(ListsGallery, () {
    group('renders', () {
      testWidgets('a page outside a gallery names the gallery it needs', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ListsGalleryPage(
              sliverBuilder: (_, _) => const SliverToBoxAdapter(),
            ),
          ),
        );

        expect(
          tester.takeException(),
          isA<FlutterError>().having(
            (error) => error.message,
            'message',
            contains('must be inside a ListsGallery'),
          ),
        );
      });
    });

    group('scrolling', () {
      late _MockPeopleListsBloc peopleBloc;
      late _MockCuratedListService listService;

      setUp(() {
        peopleBloc = _MockPeopleListsBloc();
        whenListen(
          peopleBloc,
          const Stream<PeopleListsState>.empty(),
          initialState: const PeopleListsState(),
        );
        listService = _MockCuratedListService();
        when(() => listService.recoveryNeedsRepair).thenReturn(false);
      });

      Widget page() => ListsGalleryPage(
        sliverBuilder: (_, _) => SliverFixedExtentList.builder(
          itemExtent: 100,
          itemCount: 50,
          itemBuilder: (_, index) => Text('$index'),
        ),
      );

      Widget buildSubject(ScrollController tabScroll) => testProviderScope(
        additionalOverrides: [
          curatedListsStateProvider.overrideWith(
            () => _FakeCuratedListsState(listService),
          ),
        ],
        child: BlocProvider<PeopleListsBloc>.value(
          value: peopleBloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => AdaptiveLayoutScope(child: child!),
            home: Scaffold(
              body: PrimaryScrollController(
                controller: tabScroll,
                child: ListsGallery(
                  selected: ListsGalleryKind.people,
                  onSelected: (_) {},
                  people: page(),
                  videos: page(),
                  ground: const Color(0xFF000000),
                ),
              ),
            ),
          ),
        ),
      );

      testWidgets('joins the new scroll when its tab gets one', (
        tester,
      ) async {
        final first = ScrollController();
        final second = ScrollController();
        addTearDown(first.dispose);
        addTearDown(second.dispose);
        await tester.pumpWidget(buildSubject(first));
        await tester.pumpAndSettle();
        // Only the kind on screen is part of the tab's scroll.
        expect(first.positions, hasLength(1));

        await tester.pumpWidget(buildSubject(second));
        await tester.pumpAndSettle();

        expect(first.hasClients, isFalse);
        expect(second.positions, hasLength(1));
      });
    });
  });
}
