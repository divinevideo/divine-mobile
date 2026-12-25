// ABOUTME: Tests for the New series sheet of Explore's Series tab: needs a
// ABOUTME: name, creates the series, then picks episodes or skips them.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/series_episode_picker/series_episode_picker_cubit.dart';
import 'package:openvine/features/series_discovery/cubit/create_series_cubit.dart';
import 'package:openvine/features/series_discovery/view/show_create_series_sheet.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_fields.dart';
import 'package:openvine/widgets/video_metadata/series_picker/new_video_series_form.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

class _MockTagPublisher extends Mock implements VideoSeriesTagPublisher {}

class _MockPicker extends MockCubit<SeriesEpisodePickerState>
    implements SeriesEpisodePickerCubit {}

class _MockProfileFeedCubit extends MockBloc<ProfileFeedEvent, ProfileFeedState>
    implements ProfileFeedCubit {}

/// A list store that holds none of the series it is asked for.
class _NoLists extends CuratedListsState {
  _NoLists(this._service);

  final CuratedListService _service;

  @override
  CuratedListService get service => _service;

  @override
  Future<List<CuratedList>> build() async => const [];
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final created = ExistingVideoSeries(
    '30005:${testPubkeyFromSeed(1)}:night-markets',
    name: 'Night markets',
  );

  group('showCreateSeriesSheet', () {
    late _MockCuratedListService service;
    late List<NewVideoSeries> requests;
    late List<Completer<ExistingVideoSeries?>> answers;
    late List<ExistingVideoSeries?> results;

    setUp(() {
      service = _MockCuratedListService();
      when(() => service.lists).thenReturn(const []);
      requests = [];
      answers = [];
      results = [];
    });

    Future<ExistingVideoSeries?> createSeries(NewVideoSeries request) {
      requests.add(request);
      final answer = Completer<ExistingVideoSeries?>();
      answers.add(answer);
      return answer.future;
    }

    Finder button(String label) => find.widgetWithText(DivineButton, label);

    DivineButton buttonWidget(WidgetTester tester, String label) =>
        tester.widget<DivineButton>(button(label));

    Future<void> openSheet(WidgetTester tester) async {
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            curatedListsStateProvider.overrideWith(() => _NoLists(service)),
            canPostIntoSeriesProvider.overrideWithValue(true),
            videoSeriesTagPublisherProvider.overrideWithValue(
              _MockTagPublisher(),
            ),
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => results.add(
                  await showCreateSeriesSheet(
                    context,
                    createSeries: createSeries,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    double sheetTop(WidgetTester tester, String title) =>
        tester.getTopLeft(find.text(title)).dy;

    /// Drags the form down, which shrinks the sheet it scrolls.
    Future<void> dragSheetDown(WidgetTester tester) async {
      await tester.dragFrom(
        tester.getBottomLeft(find.byType(NewVideoSeriesForm)) +
            const Offset(40, -40),
        const Offset(0, 150),
      );
      await tester.pumpAndSettle();
    }

    /// Raises a keyboard covering the lower 40% of the screen.
    double openKeyboard(WidgetTester tester) {
      final height = tester.view.physicalSize.height * 0.4;
      tester.view.viewInsets = FakeViewPadding(bottom: height);
      addTearDown(tester.view.resetViewInsets);
      return tester.view.physicalSize.height / tester.view.devicePixelRatio -
          height / tester.view.devicePixelRatio;
    }

    Future<void> nameAndCreate(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField).first, 'Night markets');
      await tester.pump();
      await tester.tap(button(l10n.seriesCreateNext));
      await tester.pump();
    }

    group('renders', () {
      testWidgets('the New series form, with Next off until it has a name', (
        tester,
      ) async {
        await openSheet(tester);

        expect(find.text(l10n.videoSeriesNewSeries), findsOneWidget);
        expect(find.text(l10n.videoSeriesNameLabel), findsOneWidget);
        expect(buttonWidget(tester, l10n.seriesCreateNext).onPressed, isNull);

        await tester.enterText(find.byType(TextField).first, 'Night markets');
        await tester.pump();

        expect(
          buttonWidget(tester, l10n.seriesCreateNext).onPressed,
          isNotNull,
        );
      });
    });

    group('keyboard', () {
      testWidgets('keeps the name field above the keyboard', (tester) async {
        final keyboardTop = openKeyboard(tester);
        await openSheet(tester);

        expect(
          tester.getBottomLeft(find.byType(TextField).first).dy,
          lessThanOrEqualTo(keyboardTop),
        );
      });

      testWidgets('grows when the keyboard opens on a dragged-down sheet', (
        tester,
      ) async {
        await openSheet(tester);
        await dragSheetDown(tester);
        final draggedTop = sheetTop(tester, l10n.videoSeriesNewSeries);

        final keyboardTop = openKeyboard(tester);
        await tester.pumpAndSettle();

        expect(
          sheetTop(tester, l10n.videoSeriesNewSeries),
          lessThan(draggedTop),
        );
        expect(
          tester.getBottomLeft(find.byType(TextField).first).dy,
          lessThanOrEqualTo(keyboardTop),
        );
      });
    });

    group('interactions', () {
      testWidgets('Next creates the series and moves on to its episodes', (
        tester,
      ) async {
        await openSheet(tester);
        await nameAndCreate(tester);

        expect(requests, [const NewVideoSeries(name: 'Night markets')]);
        expect(buttonWidget(tester, l10n.seriesCreateNext).isLoading, isTrue);

        answers.single.complete(created);
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesAddEpisodesAction), findsOneWidget);
        expect(find.text(l10n.videoSeriesNameLabel), findsNothing);
        expect(button(l10n.seriesCreateSkip), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.commonClose),
          findsNothing,
          reason: 'the series exists now, so Skip is the way out',
        );
        expect(results, isEmpty);
      });

      testWidgets('grows back to make room for the videos', (tester) async {
        await openSheet(tester);
        final fullTop = sheetTop(tester, l10n.videoSeriesNewSeries);
        await dragSheetDown(tester);
        final draggedTop = sheetTop(tester, l10n.videoSeriesNewSeries);
        expect(draggedTop, greaterThan(fullTop));

        await nameAndCreate(tester);
        answers.single.complete(created);
        await tester.pumpAndSettle();

        expect(
          sheetTop(tester, l10n.seriesAddEpisodesAction),
          lessThan(draggedTop),
        );
      });

      testWidgets('requires explicit Skip or Add after creation', (
        tester,
      ) async {
        await openSheet(tester);
        await nameAndCreate(tester);
        answers.single.complete(created);
        await tester.pumpAndSettle();

        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesAddEpisodesAction), findsOneWidget);
        await Navigator.of(
          tester.element(find.text(l10n.seriesAddEpisodesAction)),
        ).maybePop();
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesAddEpisodesAction), findsOneWidget);
        expect(results, isEmpty);
      });

      testWidgets('turns Skip off while episodes are added', (tester) async {
        await openSheet(tester);
        await nameAndCreate(tester);
        answers.single.complete(created);
        await tester.pumpAndSettle();
        expect(
          buttonWidget(tester, l10n.seriesCreateSkip).onPressed,
          isNotNull,
        );

        tester
            .element(button(l10n.seriesCreateSkip))
            .read<CreateSeriesCubit>()
            .episodesAdding(adding: true);
        // The second pump rebuilds with the state the first one delivered.
        await tester.pump();
        await tester.pump();

        expect(buttonWidget(tester, l10n.seriesCreateSkip).onPressed, isNull);
      });

      testWidgets('Skip asks first and stays put when cancelled', (
        tester,
      ) async {
        await openSheet(tester);
        await nameAndCreate(tester);
        answers.single.complete(created);
        await tester.pumpAndSettle();

        await tester.tap(button(l10n.seriesCreateSkip));
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesCreateEmptyTitle), findsOneWidget);
        expect(find.text(l10n.seriesCreateEmptyBody), findsOneWidget);

        await tester.tap(button(l10n.commonCancel));
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesCreateEmptyTitle), findsNothing);
        expect(find.text(l10n.seriesAddEpisodesAction), findsOneWidget);
        expect(results, isEmpty);
      });

      testWidgets('Skip, once agreed, closes and hands back the series', (
        tester,
      ) async {
        await openSheet(tester);
        await nameAndCreate(tester);
        answers.single.complete(created);
        await tester.pumpAndSettle();

        await tester.tap(button(l10n.seriesCreateSkip));
        await tester.pumpAndSettle();
        await tester.tap(button(l10n.seriesCreateSkip).last);
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesAddEpisodesAction), findsNothing);
        expect(results, [created]);
      });

      testWidgets('stays open and says so when the series was not created', (
        tester,
      ) async {
        await openSheet(tester);
        await nameAndCreate(tester);

        answers.single.complete(null);
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoSeriesNotCreated), findsOneWidget);
        expect(find.text(l10n.videoSeriesNameLabel), findsOneWidget);
        expect(button(l10n.seriesCreateNext), findsOneWidget);
        expect(results, isEmpty);
      });

      testWidgets('hands back nothing when closed', (tester) async {
        await openSheet(tester);

        await tester.tap(find.bySemanticsLabel(l10n.commonClose));
        await tester.pumpAndSettle();

        expect(results, [null]);
        expect(requests, isEmpty);
      });

      testWidgets('cannot be closed while the series is on its way', (
        tester,
      ) async {
        await openSheet(tester);
        await nameAndCreate(tester);

        final close = tester.widget<DivineIconButton>(
          find.ancestor(
            of: find.bySemanticsLabel(l10n.commonClose),
            matching: find.byType(DivineIconButton),
          ),
        );
        expect(close.onPressed, isNull);
        await Navigator.of(
          tester.element(find.text(l10n.videoSeriesNameLabel)),
        ).maybePop();
        // The Next spinner keeps animating while the series is on its way.
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(l10n.videoSeriesNewSeries), findsOneWidget);

        // Slow to arrive, the series still ends on Skip or Done.
        answers.single.complete(created);
        await tester.pumpAndSettle();
        expect(find.text(l10n.seriesAddEpisodesAction), findsOneWidget);
        expect(results, isEmpty);
      });

      testWidgets('locks the form while the series is on its way', (
        tester,
      ) async {
        bool focused(Finder field) => tester
            .widget<EditableText>(
              find.descendant(of: field, matching: find.byType(EditableText)),
            )
            .focusNode
            .hasFocus;
        final name = find.byType(TextField).first;
        final description = find.descendant(
          of: find.byType(ListDescriptionField),
          matching: find.byType(TextField),
        );

        await openSheet(tester);
        expect(description, findsOneWidget);
        expect(focused(name), isTrue);
        await nameAndCreate(tester);
        expect(focused(name), isFalse);

        await tester.tap(description, warnIfMissed: false);
        await tester.pump();
        expect(focused(description), isFalse);

        // A failed create hands the form back.
        answers.single.complete(null);
        await tester.pumpAndSettle();
        await tester.tap(description);
        await tester.pump();
        expect(focused(description), isTrue);
      });

      testWidgets('can be closed again once creating failed', (tester) async {
        await openSheet(tester);
        await nameAndCreate(tester);
        answers.single.complete(null);
        await tester.pumpAndSettle();

        await Navigator.of(
          tester.element(find.text(l10n.videoSeriesNameLabel)),
        ).maybePop();
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoSeriesNewSeries), findsNothing);
        expect(results, [null]);
      });

      testWidgets('offers Done instead of Skip once it holds an episode', (
        tester,
      ) async {
        await openSheet(tester);
        await nameAndCreate(tester);
        answers.single.complete(created);
        await tester.pumpAndSettle();

        tester
            .element(find.text(l10n.seriesAddEpisodesAction))
            .read<CreateSeriesCubit>()
            .episodesAdded();
        await tester.pumpAndSettle();

        expect(button(l10n.seriesCreateSkip), findsNothing);
        await tester.tap(button(l10n.listDone));
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesCreateEmptyTitle), findsNothing);
        expect(results, [created]);
      });

      testWidgets('waits for a series still on its way when closed', (
        tester,
      ) async {
        await openSheet(tester);
        await nameAndCreate(tester);

        Navigator.of(
          tester.element(find.text(l10n.videoSeriesNameLabel)),
        ).pop();
        await tester.pumpAndSettle();
        expect(results, isEmpty);

        answers.single.complete(created);
        await tester.pumpAndSettle();

        expect(results, [created]);
      });
    });
  });

  group(CreateSeriesEpisodeStep, () {
    late _MockPicker picker;
    late _MockProfileFeedCubit feed;
    late CreateSeriesCubit createCubit;

    setUpAll(() => registerFallbackValue(const <VideoEvent>[]));

    setUp(() async {
      picker = _MockPicker();
      feed = _MockProfileFeedCubit();
      when(() => picker.candidatesAmong(any())).thenReturn(const []);
      whenListen(
        feed,
        const Stream<ProfileFeedState>.empty(),
        initialState: const ProfileFeedState(status: ProfileFeedStatus.ready),
      );
      createCubit = CreateSeriesCubit(createSeries: (_) async => created);
      await createCubit.create(const NewVideoSeries(name: 'Night markets'));
    });

    tearDown(() => createCubit.close());

    Future<void> openStep(
      WidgetTester tester,
      Stream<SeriesEpisodePickerState> updates,
    ) async {
      whenListen(
        picker,
        updates,
        initialState: const SeriesEpisodePickerState(),
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    body: MultiBlocProvider(
                      providers: [
                        BlocProvider<CreateSeriesCubit>.value(
                          value: createCubit,
                        ),
                        BlocProvider<SeriesEpisodePickerCubit>.value(
                          value: picker,
                        ),
                        BlocProvider<ProfileFeedCubit>.value(value: feed),
                      ],
                      child: const CreateSeriesEpisodeStep(),
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('keeps the sheet up while episodes are added', (tester) async {
      final updates = StreamController<SeriesEpisodePickerState>();
      addTearDown(updates.close);
      await openStep(tester, updates.stream);

      updates.add(
        const SeriesEpisodePickerState(
          status: SeriesEpisodePickerStatus.adding,
        ),
      );
      await tester.pump();

      expect(createCubit.state.addingEpisodes, isTrue);
      expect(find.byType(CreateSeriesEpisodeStep), findsOneWidget);
    });

    testWidgets('clears the busy state if the picker is removed', (
      tester,
    ) async {
      final updates = StreamController<SeriesEpisodePickerState>();
      addTearDown(updates.close);
      await openStep(tester, updates.stream);

      updates.add(
        const SeriesEpisodePickerState(
          status: SeriesEpisodePickerStatus.adding,
        ),
      );
      await tester.pump();
      expect(createCubit.state.addingEpisodes, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(createCubit.state.addingEpisodes, isFalse);
    });

    testWidgets('closes the sheet once the episodes are added', (
      tester,
    ) async {
      await openStep(
        tester,
        Stream.fromIterable(const [
          SeriesEpisodePickerState(status: SeriesEpisodePickerStatus.adding),
          SeriesEpisodePickerState(
            status: SeriesEpisodePickerStatus.success,
            addedCount: 2,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CreateSeriesEpisodeStep), findsNothing);
      expect(createCubit.state.addingEpisodes, isFalse);
    });

    testWidgets('counts a partly added series as holding episodes', (
      tester,
    ) async {
      final left = VideoEvent(
        id: 'id-two',
        pubkey: testPubkeyFromSeed(1),
        eventKind: 34236,
        addressableDTag: 'two',
        title: 'Two',
        content: '',
        videoUrl: 'https://example.com/two.mp4',
        createdAt: 1704067200,
        timestamp: DateTime.utc(2024),
      );
      await openStep(
        tester,
        Stream.fromIterable([
          const SeriesEpisodePickerState(
            status: SeriesEpisodePickerStatus.adding,
          ),
          SeriesEpisodePickerState(
            status: SeriesEpisodePickerStatus.failure,
            selected: [left],
            addedCount: 1,
            seriesHoldsEpisodes: true,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(createCubit.state.hasEpisodes, isTrue);
      expect(createCubit.state.addingEpisodes, isFalse);
      expect(find.byType(CreateSeriesEpisodeStep), findsOneWidget);
    });

    testWidgets('counts a moved video whose old series kept it', (
      tester,
    ) async {
      final moved = VideoEvent(
        id: 'id-three',
        pubkey: testPubkeyFromSeed(1),
        eventKind: 34236,
        addressableDTag: 'three',
        title: 'Three',
        content: '',
        videoUrl: 'https://example.com/three.mp4',
        createdAt: 1704067200,
        timestamp: DateTime.utc(2024),
      );
      await openStep(
        tester,
        Stream.fromIterable([
          const SeriesEpisodePickerState(
            status: SeriesEpisodePickerStatus.adding,
          ),
          // In this series, but still picked to retry leaving the old one.
          SeriesEpisodePickerState(
            status: SeriesEpisodePickerStatus.failure,
            selected: [moved],
            seriesHoldsEpisodes: true,
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(createCubit.state.hasEpisodes, isTrue);
      expect(find.byType(CreateSeriesEpisodeStep), findsOneWidget);
    });

    testWidgets('says which videos were not added, and stays', (
      tester,
    ) async {
      final left = VideoEvent(
        id: 'id-one',
        pubkey: testPubkeyFromSeed(1),
        eventKind: 34236,
        addressableDTag: 'one',
        title: 'One',
        content: '',
        videoUrl: 'https://example.com/one.mp4',
        createdAt: 1704067200,
        timestamp: DateTime.utc(2024),
      );
      await openStep(
        tester,
        Stream.fromIterable([
          const SeriesEpisodePickerState(
            status: SeriesEpisodePickerStatus.adding,
          ),
          SeriesEpisodePickerState(
            status: SeriesEpisodePickerStatus.failure,
            selected: [left],
          ),
        ]),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.seriesAddEpisodesFailure(1)), findsOneWidget);
      expect(find.byType(CreateSeriesEpisodeStep), findsOneWidget);
      expect(createCubit.state.addingEpisodes, isFalse);
      expect(createCubit.state.hasEpisodes, isFalse);
    });
  });
}
