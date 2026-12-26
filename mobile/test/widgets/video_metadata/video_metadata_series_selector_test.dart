// ABOUTME: Tests a new post's Series field and the sheet it opens: picking
// ABOUTME: one of the creator's series, no series, or naming a new one.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_series_selector.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

/// Hands out [service] as the account's loaded list service.
class _ListsState extends CuratedListsState {
  _ListsState(this.currentService, {this.loaded});

  final CuratedListService currentService;

  /// Holds the lists loading until it completes.
  final Future<void>? loaded;

  @override
  CuratedListService get service => currentService;

  @override
  Future<List<CuratedList>> build() async {
    await loaded;
    return const [];
  }
}

/// Keeps the editor's series and tags as the field sets them, and saves no
/// draft.
class _EditorNotifier extends VideoEditorNotifier {
  _EditorNotifier(
    this._initial, {
    this.title = '',
    this.tags = const {},
    this.scheduledAt,
  });

  final VideoSeriesSelection? _initial;
  final String title;
  final Set<String> tags;
  final DateTime? scheduledAt;

  @override
  VideoEditorProviderState build() => VideoEditorProviderState(
    seriesSelection: _initial,
    title: title,
    tags: tags,
    scheduledAt: scheduledAt,
  );

  @override
  void setSeriesSelection(VideoSeriesSelection? selection) => state = state
      .copyWith(seriesSelection: selection, clearSeriesSelection: true)
      .copyWith(seriesSelection: selection);

  @override
  void triggerAutosave() {
    // Intentional no-op: these tests read the editor's state, not its drafts.
  }
}

/// A session that renders [maxOutputDuration] at most.
class _ClipManager extends ClipManagerNotifier {
  _ClipManager(this._maxOutputDuration);

  final Duration _maxOutputDuration;

  @override
  ClipManagerState build() =>
      ClipManagerState(maxOutputDuration: _maxOutputDuration);
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final owner = testPubkeyFromSeed(1);

  CuratedList series(String id, String name, {int episodes = 0}) => CuratedList(
    id: id,
    name: name,
    pubkey: owner,
    videoEventIds: [for (var i = 1; i <= episodes; i++) '34236:$owner:ep-$i'],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    playOrder: PlayOrder.manual,
    preservedTags: const [
      ['series', 'true'],
    ],
  );

  late _MockCuratedListService service;
  late List<CuratedList> lists;
  late List<VoidCallback> listeners;

  setUp(() {
    service = _MockCuratedListService();
    lists = [
      series('neighbors', 'Meet the neighbors', episodes: 12),
      series('thoughts', 'Shower thoughts', episodes: 31),
    ];
    when(() => service.isCurrentSession).thenReturn(true);
    when(() => service.myLists).thenAnswer((_) => lists);
    listeners = [];
    when(() => service.addListener(any())).thenAnswer((invocation) {
      listeners.add(invocation.positionalArguments.single as VoidCallback);
    });
    when(() => service.removeListener(any())).thenAnswer((_) {});
  });

  Future<ProviderContainer> pumpField(
    WidgetTester tester, {
    VideoSeriesSelection? current,
    Size size = const Size(800, 1200),
    Future<void>? listsLoaded,
    bool sixtySeconds = false,
    String title = '',
    int seriesPartIndex = 0,
    Map<String, List<String>> seriesTags = const {},
    Set<String> postTags = const {},
    bool episodeTagsEnabled = false,
    DateTime? scheduledAt,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      testMaterialApp(
        additionalOverrides: [
          isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags)
              .overrideWithValue(episodeTagsEnabled),
          authServiceProvider.overrideWithValue(
            createMockAuthService(currentPublicKeyHex: owner),
          ),
          curatedListsStateProvider.overrideWith(
            () => _ListsState(service, loaded: listsLoaded),
          ),
          myListsWithThumbnailsProvider.overrideWith(
            (ref) async => const <CuratedList>[],
          ),
          videoEditorProvider.overrideWith(
            () => _EditorNotifier(
              current,
              title: title,
              tags: postTags,
              scheduledAt: scheduledAt,
            ),
          ),
          clipManagerProvider.overrideWith(
            () => _ClipManager(
              sixtySeconds
                  ? VideoEditorConstants.seriesMaxDuration
                  : VideoEditorConstants.maxDuration,
            ),
          ),
          seriesTagsForPostProvider.overrideWithValue(
            (series) async => seriesTags[series.coordinate] ?? const [],
          ),
        ],
        home: Scaffold(
          body: VideoMetadataSeriesSelector(seriesPartIndex: seriesPartIndex),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(VideoMetadataSeriesSelector)),
    );
  }

  VideoSeriesSelection? seriesOf(ProviderContainer container) =>
      container.read(videoEditorProvider).seriesSelection;

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.byType(VideoMetadataSeriesSelector));
    await tester.pumpAndSettle();
  }

  /// Shows a keyboard [height] logical pixels tall.
  Future<void> openKeyboard(
    WidgetTester tester, {
    required double height,
  }) async {
    tester.view.viewInsets = FakeViewPadding(
      bottom: height * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
  }

  /// The space between the description field and the bottom of the sheet,
  /// or the top of a keyboard [keyboard] pixels tall.
  double gapBelowFields(WidgetTester tester, {double keyboard = 0}) {
    final description = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == l10n.listDescriptionLabel,
    );
    final sheetBottom = tester.getBottomLeft(find.byType(VineBottomSheet)).dy;
    final fieldBottom = tester.getBottomLeft(description).dy;
    return sheetBottom - keyboard - fieldBottom;
  }

  group(VideoMetadataSeriesSelector, () {
    group('renders', () {
      testWidgets('says None for a post in no series', (tester) async {
        await pumpField(tester);

        expect(find.text(l10n.videoMetadataSeriesLabel), findsOneWidget);
        expect(find.text(l10n.videoMetadataSeriesNone), findsOneWidget);
      });

      testWidgets('names the series and the episode the post becomes', (
        tester,
      ) async {
        await pumpField(
          tester,
          current: ExistingVideoSeries('30005:$owner:neighbors'),
        );

        expect(
          find.text(l10n.videoMetadataSeriesValue('Meet the neighbors', '13')),
          findsOneWidget,
        );
      });

      testWidgets('says Unnamed for a series known by address alone', (
        tester,
      ) async {
        await pumpField(
          tester,
          current: ExistingVideoSeries('30005:$owner:gone'),
        );

        expect(
          find.text(
            l10n.videoMetadataSeriesValue(l10n.videoMetadataSeriesUnnamed, '1'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('starts a new series at its first episode', (tester) async {
        await pumpField(
          tester,
          current: const NewVideoSeries(name: 'Road trip'),
        );

        expect(
          find.text(l10n.videoMetadataSeriesValue('Road trip', '1')),
          findsOneWidget,
        );
      });
    });

    group('for a post with a post time', () {
      final scheduledAt = DateTime.utc(2030, 1, 1, 9);

      testWidgets('names the series without an episode number', (tester) async {
        await pumpField(
          tester,
          current: ExistingVideoSeries('30005:$owner:neighbors'),
          scheduledAt: scheduledAt,
        );

        expect(find.text('Meet the neighbors'), findsOneWidget);
      });

      testWidgets('lists the series without the episode the post would '
          'be', (tester) async {
        await pumpField(
          tester,
          current: ExistingVideoSeries('30005:$owner:neighbors'),
          scheduledAt: scheduledAt,
        );
        await openSheet(tester);

        expect(
          find.text(l10n.videoSeriesPickerEpisodeCount(12)),
          findsOneWidget,
        );
        expect(
          find.text(l10n.videoSeriesPickerEpisodeCount(31)),
          findsOneWidget,
        );
      });

      testWidgets('lists a new series without an episode number', (
        tester,
      ) async {
        await pumpField(
          tester,
          current: const NewVideoSeries(name: 'Road trip'),
          scheduledAt: scheduledAt,
        );
        await openSheet(tester);

        // The row's line and the button below the list.
        expect(find.text(l10n.videoSeriesNewSeries), findsNWidgets(2));
        expect(
          find.textContaining(l10n.videoSeriesPickerBecomesEpisode('1')),
          findsNothing,
        );
      });
    });

    group('sheet', () {
      testWidgets("lists the creator's series and what the post would be", (
        tester,
      ) async {
        await pumpField(tester);
        await openSheet(tester);

        expect(find.text(l10n.videoSeriesPickerTitle), findsOneWidget);
        expect(find.text('Meet the neighbors'), findsOneWidget);
        expect(
          find.text(
            '${l10n.videoSeriesPickerEpisodeCount(12)} · '
            '${l10n.videoSeriesPickerWouldBeEpisode('13')}',
          ),
          findsOneWidget,
        );
        expect(find.text('Shower thoughts'), findsOneWidget);
        expect(find.text(l10n.videoSeriesPickerNoSeries), findsOneWidget);
        expect(find.text(l10n.videoSeriesNewSeries), findsOneWidget);
      });

      testWidgets('shows the whole line of the picked series on a phone', (
        tester,
      ) async {
        await pumpField(
          tester,
          current: ExistingVideoSeries('30005:$owner:thoughts'),
          size: const Size(402, 874),
        );
        await openSheet(tester);

        final line = find.text(
          '${l10n.videoSeriesPickerEpisodeCount(31)} · '
          '${l10n.videoSeriesPickerBecomesEpisode('32')}',
        );
        expect(line, findsOneWidget);
        expect(
          tester.renderObject<RenderParagraph>(line).didExceedMaxLines,
          isFalse,
          reason: 'the episode the post becomes must not be cut short',
        );
      });

      testWidgets('posts into the series picked and confirmed', (
        tester,
      ) async {
        final container = await pumpField(tester);
        await openSheet(tester);

        await tester.tap(find.text('Shower thoughts'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            '${l10n.videoSeriesPickerEpisodeCount(31)} · '
            '${l10n.videoSeriesPickerBecomesEpisode('32')}',
          ),
          findsOneWidget,
        );
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(
          seriesOf(container),
          ExistingVideoSeries('30005:$owner:thoughts', name: 'Shower thoughts'),
        );
        expect(
          find.text(l10n.videoMetadataSeriesValue('Shower thoughts', '32')),
          findsOneWidget,
        );
      });

      testWidgets('fills in the tags the series gives its episodes', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          episodeTagsEnabled: true,
          seriesTags: {
            '30005:$owner:thoughts': ['showerthoughts', 'comedy'],
          },
        );
        await openSheet(tester);

        await tester.tap(find.text('Shower thoughts'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(
          container.read(videoEditorProvider).tags,
          {'showerthoughts', 'comedy'},
        );
      });

      testWidgets('takes the post out of its series with No series', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          current: ExistingVideoSeries('30005:$owner:neighbors'),
        );
        await openSheet(tester);

        await tester.tap(find.text(l10n.videoSeriesPickerNoSeries));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(seriesOf(container), isNull);
      });

      testWidgets('keeps a new series asked for on reopening the sheet', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          current: const NewVideoSeries(name: 'Road trip'),
        );
        await openSheet(tester);

        expect(find.text('Road trip'), findsOneWidget);
        expect(
          find.text(
            '${l10n.videoSeriesNewSeries} · '
            '${l10n.videoSeriesPickerBecomesEpisode('1')}',
          ),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(seriesOf(container), const NewVideoSeries(name: 'Road trip'));
      });

      testWidgets('keeps the open sheet working when the lists load', (
        tester,
      ) async {
        final loaded = Completer<void>();
        lists = [];
        final container = await pumpField(
          tester,
          listsLoaded: loaded.future,
        );
        await openSheet(tester);

        lists = [series('thoughts', 'Shower thoughts', episodes: 31)];
        loaded.complete();
        for (final listener in listeners) {
          listener();
        }
        await tester.pumpAndSettle();
        await tester.tap(find.text('Shower thoughts'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          seriesOf(container),
          ExistingVideoSeries('30005:$owner:thoughts', name: 'Shower thoughts'),
        );
      });

      testWidgets('leaves the post as it was when closed', (tester) async {
        final current = ExistingVideoSeries('30005:$owner:neighbors');
        final container = await pumpField(tester, current: current);
        await openSheet(tester);

        await tester.tap(find.text('Shower thoughts'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(l10n.commonClose));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoSeriesPickerTitle), findsNothing);
        expect(seriesOf(container), current);
      });

      testWidgets('closes when dragged down to a strip', (tester) async {
        const screen = Size(390, 844);
        await pumpField(tester, size: screen);
        await openSheet(tester);
        final top = tester.getTopLeft(find.byType(VineBottomSheet)).dy;

        // Too slow for a fling, which would close the sheet anyway.
        await tester.timedDrag(
          find.text('Meet the neighbors'),
          Offset(0, screen.height * 0.78 - top),
          const Duration(seconds: 3),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheet), findsNothing);
      });

      testWidgets('stays open when dragged down to a third', (tester) async {
        const screen = Size(390, 844);
        await pumpField(tester, size: screen);
        await openSheet(tester);
        final top = tester.getTopLeft(find.byType(VineBottomSheet)).dy;

        await tester.timedDrag(
          find.text('Meet the neighbors'),
          Offset(0, screen.height * 0.65 - top),
          const Duration(seconds: 3),
        );
        await tester.pumpAndSettle();

        expect(
          tester.getTopLeft(find.byType(VineBottomSheet)).dy,
          greaterThan(screen.height * 0.6),
        );
      });

      testWidgets('closes on a flick down', (tester) async {
        await pumpField(tester, size: const Size(390, 844));
        await openSheet(tester);

        await tester.fling(
          find.text('Meet the neighbors'),
          const Offset(0, 60),
          1500,
        );
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheet), findsNothing);
        expect(find.byType(VideoMetadataSeriesSelector), findsOneWidget);
      });
    });

    group('new series', () {
      Finder newSeriesButton() =>
          find.widgetWithText(DivineButton, l10n.videoSeriesNewSeries);

      Future<void> openForm(WidgetTester tester) async {
        await tester.tap(newSeriesButton());
        await tester.pumpAndSettle();
      }

      Finder field(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );

      testWidgets('turns the same sheet to the form', (tester) async {
        await pumpField(tester);
        await openSheet(tester);
        await openForm(tester);

        // One sheet, now on its New series page, with no New series button.
        expect(find.byType(VineBottomSheet), findsOneWidget);
        expect(find.text(l10n.videoSeriesPickerTitle), findsNothing);
        expect(find.text(l10n.videoSeriesNewSeries), findsOneWidget);
        expect(newSeriesButton(), findsNothing);
        expect(field(l10n.videoSeriesNameLabel), findsOneWidget);
        expect(field(l10n.listDescriptionLabel), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.commonBack), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.commonClose), findsNothing);
      });

      /// Raises a keyboard over the lower half of [screen], the surface
      /// pumpField laid the app out on, and returns where its top edge sits.
      /// The surface is not tester.view's size, so the keyboard is measured
      /// on the surface rather than on the view.
      Future<double> raiseKeyboard(WidgetTester tester, Size screen) async {
        final keyboard = screen.height / 2;
        tester.view.viewInsets = FakeViewPadding(
          bottom: keyboard * tester.view.devicePixelRatio,
        );
        addTearDown(tester.view.resetViewInsets);
        await tester.pumpAndSettle();
        return screen.height - keyboard;
      }

      testWidgets('keeps the name field above the keyboard', (tester) async {
        const screen = Size(400, 870);
        await pumpField(tester, size: screen);
        await openSheet(tester);
        await openForm(tester);

        final keyboardTop = await raiseKeyboard(tester, screen);

        expect(
          tester.getBottomLeft(field(l10n.videoSeriesNameLabel)).dy,
          lessThanOrEqualTo(keyboardTop),
        );
      });

      testWidgets('scrolls the field being typed in above the keyboard', (
        tester,
      ) async {
        // On a small phone the description field sits partly under the
        // keyboard even with the sheet at its largest size.
        const screen = Size(360, 640);
        await pumpField(tester, size: screen);
        await openSheet(tester);
        await openForm(tester);
        final keyboardTop = await raiseKeyboard(tester, screen);

        await tester.tap(field(l10n.listDescriptionLabel));
        await tester.pumpAndSettle();

        expect(
          tester.getBottomLeft(field(l10n.listDescriptionLabel)).dy,
          lessThanOrEqualTo(keyboardTop),
        );
      });

      testWidgets('goes back to the series with the pick unchanged', (
        tester,
      ) async {
        final container = await pumpField(tester);
        await openSheet(tester);
        await tester.tap(find.text('Shower thoughts'));
        await tester.pumpAndSettle();
        await openForm(tester);

        await tester.tap(find.bySemanticsLabel(l10n.commonBack));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoSeriesPickerTitle), findsOneWidget);
        expect(newSeriesButton(), findsOneWidget);
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();
        expect(
          seriesOf(container),
          ExistingVideoSeries('30005:$owner:thoughts', name: 'Shower thoughts'),
        );
      });

      testWidgets('goes back to the series on a back gesture', (tester) async {
        final container = await pumpField(tester);
        await openSheet(tester);
        await openForm(tester);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        // The sheet is still open, on its list of series.
        expect(find.text(l10n.videoSeriesPickerTitle), findsOneWidget);
        expect(field(l10n.videoSeriesNameLabel), findsNothing);
        expect(seriesOf(container), isNull);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoSeriesPickerTitle), findsNothing);
      });

      testWidgets('keeps what was typed when the form is opened again', (
        tester,
      ) async {
        await pumpField(tester);
        await openSheet(tester);
        await openForm(tester);
        await tester.enterText(field(l10n.videoSeriesNameLabel), 'Road trip');
        await tester.pump();

        await tester.tap(find.bySemanticsLabel(l10n.commonBack));
        await tester.pumpAndSettle();
        await openForm(tester);

        expect(
          tester
              .widget<TextField>(field(l10n.videoSeriesNameLabel))
              .controller
              ?.text,
          'Road trip',
        );
      });

      testWidgets('needs a name before it can be confirmed', (tester) async {
        final container = await pumpField(tester);
        await openSheet(tester);
        await openForm(tester);

        await tester.enterText(field(l10n.videoSeriesNameLabel), '   ');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        // A blank name keeps the form open and names no series.
        expect(field(l10n.videoSeriesNameLabel), findsOneWidget);
        expect(seriesOf(container), isNull);
      });

      testWidgets('posts into a new series named on the form', (tester) async {
        final container = await pumpField(tester);
        await openSheet(tester);
        await openForm(tester);

        await tester.enterText(field(l10n.videoSeriesNameLabel), ' Road trip ');
        await tester.enterText(
          field(l10n.listDescriptionLabel),
          'Six seconds a day across the country.',
        );
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheet), findsNothing);
        expect(
          seriesOf(container),
          const NewVideoSeries(
            name: 'Road trip',
            description: 'Six seconds a day across the country.',
          ),
        );
        expect(
          find.text(l10n.videoMetadataSeriesValue('Road trip', '1')),
          findsOneWidget,
        );
      });

      testWidgets('fits the sheet to the form with the keyboard closed', (
        tester,
      ) async {
        await pumpField(tester);
        await openSheet(tester);
        await openForm(tester);

        expect(gapBelowFields(tester), closeTo(16, 1));
      });

      testWidgets('raises the fields above the keyboard', (tester) async {
        await pumpField(tester);
        await openSheet(tester);
        await openForm(tester);

        await openKeyboard(tester, height: 600);

        expect(gapBelowFields(tester, keyboard: 600), closeTo(16, 1));
      });

      testWidgets('gives the list its height back', (tester) async {
        await pumpField(tester);
        await openSheet(tester);
        final listHeight = tester.getSize(find.byType(VineBottomSheet)).height;
        await openForm(tester);
        expect(
          tester.getSize(find.byType(VineBottomSheet)).height,
          isNot(closeTo(listHeight, 1)),
        );

        await tester.tap(find.bySemanticsLabel(l10n.commonBack));
        // Frame by frame, as the list grows back through heights at which a
        // drag down would close it.
        await tester.pumpAndSettle(const Duration(milliseconds: 16));

        expect(
          tester.getSize(find.byType(VineBottomSheet)).height,
          closeTo(listHeight, 1),
        );
      });

      testWidgets('prefills only the inherited tag also in the caption', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          episodeTagsEnabled: true,
          seriesTags: {
            '30005:$owner:thoughts': ['travel', 'comedy'],
          },
        );
        final notifier = container.read(videoEditorProvider.notifier);
        await notifier.pickSeries(
          ExistingVideoSeries('30005:$owner:thoughts', name: 'Shower thoughts'),
        );
        notifier.updateMetadata(description: 'Day one #travel');
        await tester.pumpAndSettle();
        expect(container.read(videoEditorProvider).tags, {'travel', 'comedy'});

        await openSheet(tester);
        await openForm(tester);
        expect(find.text('travel'), findsOneWidget);
        expect(find.text('comedy'), findsNothing);
      });

      testWidgets('does not prefill episode tags by default', (tester) async {
        final container = await pumpField(tester, postTags: {'travel'});
        await openSheet(tester);
        await openForm(tester);

        expect(field(l10n.videoSeriesEpisodeTagsLabel), findsNothing);
        await tester.enterText(field(l10n.videoSeriesNameLabel), 'Road trip');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(seriesOf(container), const NewVideoSeries(name: 'Road trip'));
      });

      testWidgets("starts a new series' episode tags with the post's own", (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          postTags: {'travel'},
          episodeTagsEnabled: true,
        );
        await openSheet(tester);
        await openForm(tester);

        expect(field(l10n.videoSeriesEpisodeTagsLabel), findsOneWidget);
        expect(find.text('travel'), findsOneWidget);

        await tester.enterText(field(l10n.videoSeriesNameLabel), 'Road trip');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(
          seriesOf(container),
          const NewVideoSeries(name: 'Road trip', tags: ['travel']),
        );
      });

      testWidgets('creates nothing until the post goes out', (tester) async {
        await pumpField(tester);
        await openSheet(tester);
        await openForm(tester);

        await tester.enterText(field(l10n.videoSeriesNameLabel), 'Road trip');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        verifyNever(
          () => service.createSeries(
            any(),
            description: any(named: 'description'),
          ),
        );
      });
    });
    group('60s recording', () {
      Finder field(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );

      String nameTyped(WidgetTester tester) => tester
          .widget<TextField>(field(l10n.videoSeriesNameLabel))
          .controller!
          .text;

      testWidgets("names the new series after part 1's title", (
        tester,
      ) async {
        await pumpField(
          tester,
          sixtySeconds: true,
          title: ' Road trip ',
          seriesPartIndex: 2,
        );

        expect(
          find.text(l10n.videoMetadataSeriesValue('Road trip', '3')),
          findsOneWidget,
        );
        expect(find.text(l10n.videoMetadataSeriesNone), findsNothing);
      });

      testWidgets('calls an untitled recording New series', (tester) async {
        await pumpField(tester, sixtySeconds: true);

        expect(
          find.text(
            l10n.videoMetadataSeriesValue(l10n.videoSeriesNewSeries, '1'),
          ),
          findsOneWidget,
        );
      });

      testWidgets('opens only the New series form, filled in', (tester) async {
        await pumpField(tester, sixtySeconds: true, title: 'Road trip');
        await openSheet(tester);

        expect(field(l10n.videoSeriesNameLabel), findsOneWidget);
        expect(nameTyped(tester), equals('Road trip'));
        expect(find.text(l10n.videoSeriesPickerTitle), findsNothing);
        expect(find.text('Shower thoughts'), findsNothing);
        expect(find.text(l10n.videoSeriesPickerNoSeries), findsNothing);
        expect(find.bySemanticsLabel(l10n.commonClose), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.commonBack), findsNothing);
      });

      testWidgets('fits the sheet to the form with the keyboard closed', (
        tester,
      ) async {
        await pumpField(tester, sixtySeconds: true);
        await openSheet(tester);

        expect(gapBelowFields(tester), closeTo(16, 1));
      });

      testWidgets('raises the fields above the keyboard', (tester) async {
        await pumpField(tester, sixtySeconds: true);
        await openSheet(tester);

        await openKeyboard(tester, height: 600);

        expect(gapBelowFields(tester, keyboard: 600), closeTo(16, 1));
      });

      testWidgets('posts into the new series named on the form', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          sixtySeconds: true,
          title: 'Road trip',
        );
        await openSheet(tester);

        await tester.enterText(field(l10n.videoSeriesNameLabel), 'Day one');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(seriesOf(container), const NewVideoSeries(name: 'Day one'));
        expect(
          find.text(l10n.videoMetadataSeriesValue('Day one', '1')),
          findsOneWidget,
        );
      });

      testWidgets('prefills a recording with the title and post tags', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          sixtySeconds: true,
          title: 'Road trip',
          postTags: {'travel'},
          episodeTagsEnabled: true,
        );
        await openSheet(tester);
        expect(nameTyped(tester), 'Road trip');
        expect(find.text('travel'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();
        expect(
          seriesOf(container),
          const NewVideoSeries(name: 'Road trip', tags: ['travel']),
        );
      });

      testWidgets('renaming a recording keeps its chosen episode tags', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          sixtySeconds: true,
          current: const NewVideoSeries(
            name: 'Day one',
            description: 'The climb',
            tags: ['travel'],
          ),
          postTags: {'comedy'},
          episodeTagsEnabled: true,
        );
        await openSheet(tester);
        expect(find.text('travel'), findsOneWidget);
        expect(find.text('comedy'), findsNothing);
        await tester.enterText(field(l10n.videoSeriesNameLabel), 'Summit');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(
          seriesOf(container),
          const NewVideoSeries(
            name: 'Summit',
            description: 'The climb',
            tags: ['travel'],
          ),
        );
        // Renaming does not re-add a default removed from the current post.
        expect(container.read(videoEditorProvider).tags, {'comedy'});
      });

      testWidgets('renaming a recording keeps hidden defaults off the post', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          sixtySeconds: true,
          current: const NewVideoSeries(name: 'Day one', tags: ['travel']),
        );
        await openSheet(tester);
        expect(field(l10n.videoSeriesEpisodeTagsLabel), findsNothing);
        await tester.enterText(field(l10n.videoSeriesNameLabel), 'Summit');
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        expect(
          seriesOf(container),
          const NewVideoSeries(name: 'Summit', tags: ['travel']),
        );
        expect(container.read(videoEditorProvider).tags, isEmpty);
      });

      testWidgets('keeps the series an earlier try created', (tester) async {
        final created = ExistingVideoSeries(
          '30005:$owner:road-trip',
          name: 'Road trip',
        );
        final container = await pumpField(
          tester,
          sixtySeconds: true,
          current: created,
          seriesPartIndex: 1,
        );
        expect(
          find.text(l10n.videoMetadataSeriesValue('Road trip', '2')),
          findsOneWidget,
        );

        await openSheet(tester);

        expect(field(l10n.videoSeriesNameLabel), findsNothing);
        expect(seriesOf(container), created);
      });

      testWidgets('closes on a back gesture and keeps the series', (
        tester,
      ) async {
        final container = await pumpField(
          tester,
          sixtySeconds: true,
          current: const NewVideoSeries(name: 'Day one'),
        );
        await openSheet(tester);
        expect(nameTyped(tester), equals('Day one'));

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(field(l10n.videoSeriesNameLabel), findsNothing);
        expect(seriesOf(container), const NewVideoSeries(name: 'Day one'));
      });
    });
  });
}
