// ABOUTME: Tests for VideoEditorFilterBottomBar: the filter categories, their
// ABOUTME: sync with the grid's scroll, picking a filter and the bar's height.

import 'dart:math';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/filter_editor/video_editor_filter_bloc.dart';
import 'package:openvine/blocs/video_editor/filter_favorites/filter_favorites_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/models/video_editor/filter_settings.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/repositories/filter_favorites_repository.dart';
import 'package:openvine/widgets/video_editor/filter_editor/video_editor_filter_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/filter_editor/video_editor_filter_settings_panel.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_picker.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:shared_preferences/shared_preferences.dart';

class _MockProImageEditorState extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockProImageEditorState';
}

class _MockStateManager extends Mock implements StateManager {}

class _Clips extends ClipManagerNotifier {
  _Clips(this._clips);

  final List<DivineVideoClip> _clips;

  @override
  ClipManagerState build() => ClipManagerState(clips: _clips);
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoEditorFilterBottomBar, () {
    late VideoEditorFilterBloc bloc;
    late FilterFavoritesCubit favorites;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      favorites = FilterFavoritesCubit(
        repository: FilterFavoritesRepository(
          await SharedPreferences.getInstance(),
        ),
      );
    });
    tearDown(() => favorites.close());

    /// [navigationBarHeight] is the height of the system navigation bar the
    /// bar reaches under.
    ///
    /// The bloc is created here, inside the test's zone: one created in
    /// setUp emits outside it, and the bar never hears of a pick.
    Widget buildWidget({
      double navigationBarHeight = 0,
      ProImageEditorState? editor,
      List<DivineVideoClip> clips = const [],
      double? width,
    }) {
      bloc = VideoEditorFilterBloc();
      addTearDown(bloc.close);
      return ProviderScope(
        overrides: [clipManagerProvider.overrideWith(() => _Clips(clips))],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  viewPadding: EdgeInsets.only(bottom: navigationBarHeight),
                ),
                child: VideoEditorScope(
                  editorKey: GlobalKey(),
                  editorOverride: editor,
                  removeAreaKey: GlobalKey(),
                  onOpenCamera: () {},
                  onAddStickers: () {},
                  onOpenClipsEditor: () {},
                  onOpenMusicLibrary: () {},
                  onOpenVoiceOver: () {},
                  onOpenCaptions: () {},
                  onOpenEffects: () {},
                  onAddEditTextLayer: ([_]) async => null,
                  originalClipAspectRatio: 9 / 16,
                  bodySizeNotifier: ValueNotifier(Size.zero),
                  zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
                  playTimeNotifier: ValueNotifier(Duration.zero),
                  playheadAdvancingNotifier: ValueNotifier<bool>(false),
                  fromLibrary: false,
                  child: Align(
                    alignment: .bottomCenter,
                    child: MultiBlocProvider(
                      providers: [
                        BlocProvider.value(value: bloc),
                        BlocProvider.value(value: favorites),
                      ],
                      child: SizedBox(
                        width: width,
                        child: const VideoEditorFilterBottomBar(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    void usePhoneSize(WidgetTester tester) {
      tester.view.physicalSize = const Size(402, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
    }

    final categoryLabels = {
      EditorFilterCategory.natural: l10n.videoEditorFilterCategoryNatural,
      EditorFilterCategory.vibrant: l10n.videoEditorFilterCategoryVibrant,
      EditorFilterCategory.warm: l10n.videoEditorFilterCategoryWarm,
      EditorFilterCategory.cool: l10n.videoEditorFilterCategoryCool,
      EditorFilterCategory.vintage: l10n.videoEditorFilterCategoryVintage,
      EditorFilterCategory.blackAndWhite:
          l10n.videoEditorFilterCategoryBlackAndWhite,
      EditorFilterCategory.tints: l10n.videoEditorFilterCategoryTints,
    };

    Finder grid() => find.byType(CustomScrollView);

    Finder tab(EditorFilterCategory category) => find.descendant(
      of: find.byType(TabBar),
      matching: find.text(categoryLabels[category]!),
    );

    Finder header(EditorFilterCategory category) => find.descendant(
      of: find.byType(SliverToBoxAdapter, skipOffstage: false),
      matching: find.text(categoryLabels[category]!, skipOffstage: false),
      skipOffstage: false,
    );

    Finder tile(String name) => find.descendant(
      of: find.byType(SliverGrid),
      matching: find.text(name),
    );

    EditorFilterCategory highlighted(WidgetTester tester) =>
        EditorFilterCategory.values[tester
            .widget<TabBar>(find.byType(TabBar))
            .controller!
            .index];

    /// Scrolls the grid by [dy] with a finger that stops before it lifts, so
    /// the grid does not fling on past the target.
    Future<void> scrollGridBy(WidgetTester tester, double dy) async {
      final gesture = await tester.startGesture(tester.getCenter(grid()));
      await gesture.moveBy(Offset(0, dy.sign * kDragSlopDefault));
      await gesture.moveBy(Offset(0, dy));
      await tester.pump(const Duration(milliseconds: 200));
      await gesture.up();
      await tester.pumpAndSettle();
    }

    group('renders', () {
      testWidgets('scrolls on under the system navigation bar, and lets the '
          'last row clear it', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget(navigationBarHeight: 48));

        final bar = find.byType(VideoEditorFilterBottomBar);
        expect(
          tester.getSize(bar).height,
          moreOrLessEquals(
            VideoEditorFilterBottomBar.heightOf(tester.element(bar)) + 48,
          ),
        );
        expect(tester.getRect(grid()).bottom, 600);
        await tester.drag(grid(), const Offset(0, -5000));
        await tester.pumpAndSettle();
        final lastRowBottom = [
          for (final filter in EditorFilterCategory.values.last.filters)
            tester.getRect(tile(filter.name)).bottom,
        ].reduce(max);
        expect(lastRowBottom, lessThanOrEqualTo(600 - 48));
      });

      testWidgets('lays the grid out across its own width, not the screen', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(1194, 834);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        // Beside the preview of a wide window the bar is narrower than the
        // screen: 300 wide fits three 64 px tiles between its 16 px edges.
        await tester.pumpWidget(buildWidget(width: 300));

        final delegate =
            tester
                    .widget<SliverGrid>(find.byType(SliverGrid).first)
                    .gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount;
        expect(delegate.crossAxisCount, equals(3));
      });
    });

    group('navigation', () {
      testWidgets('tapping a category scrolls to its section, highlights it '
          'and shows its filters under its title', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        final gridRect = tester.getRect(grid());

        for (final category in EditorFilterCategory.values) {
          await tester.ensureVisible(tab(category));
          await tester.pumpAndSettle();
          await tester.tap(tab(category));
          await tester.pumpAndSettle();

          expect(highlighted(tester), category);
          final title = tester.getRect(header(category));
          final position = tester
              .widget<CustomScrollView>(grid())
              .controller!
              .position;
          // The last sections are too short to scroll to the top: their jump
          // stops at the end of the grid.
          if (position.pixels < position.maxScrollExtent) {
            expect(title.top - gridRect.top, inInclusiveRange(0, 10));
          }
          final nextIndex = category.index + 1;
          final next = nextIndex < EditorFilterCategory.values.length
              ? header(EditorFilterCategory.values[nextIndex])
              : null;
          for (final filter in category.filters) {
            final rect = tester.getRect(tile(filter.name));
            expect(gridRect.contains(rect.center), isTrue, reason: filter.name);
            expect(
              rect.top,
              greaterThanOrEqualTo(title.bottom),
              reason: filter.name,
            );
            if (next != null && tester.any(next)) {
              expect(
                rect.bottom,
                lessThanOrEqualTo(tester.getRect(next).top),
                reason: filter.name,
              );
            }
          }
        }
      });

      testWidgets('scrolling through the grid highlights every category in '
          'turn, the last ones too short to reach the top included', (
        tester,
      ) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        final position = tester
            .widget<CustomScrollView>(grid())
            .controller!
            .position;

        final seen = [highlighted(tester)];
        while (position.pixels < position.maxScrollExtent) {
          await scrollGridBy(tester, -20);
          if (highlighted(tester) != seen.last) seen.add(highlighted(tester));
        }

        expect(seen, EditorFilterCategory.values);
      });
    });

    group('interactions', () {
      testWidgets('tapping a filter picks it and marks only its tile as '
          'selected for screen readers', (tester) async {
        usePhoneSize(tester);
        final warm = EditorFilterCategory.warm.filters;
        await tester.pumpWidget(buildWidget());
        await tester.ensureVisible(tab(EditorFilterCategory.warm));
        await tester.pumpAndSettle();
        await tester.tap(tab(EditorFilterCategory.warm));
        await tester.pumpAndSettle();
        // Nothing is picked when the picker opens.
        expect(
          tester.getSemantics(find.bySemanticsLabel(warm[1].name)),
          isSemantics(isSelected: false),
        );

        await tester.tap(tile(warm[1].name));
        await tester.pumpAndSettle();

        expect(bloc.state.selectedFilter?.name, warm[1].name);
        expect(
          tester.getSemantics(find.bySemanticsLabel(warm[1].name)),
          isSemantics(isSelected: true, isButton: true),
        );
        expect(
          tester.getSemantics(find.bySemanticsLabel(warm[0].name)),
          isSemantics(isSelected: false),
        );
      });

      testWidgets('shows the settings of the picked filter while they are '
          'open, and the picker again once they close', (tester) async {
        usePhoneSize(tester);
        final crema = editorFilterNamed('Crema')!;
        await tester.pumpWidget(buildWidget());

        bloc
          ..add(VideoEditorFilterSelected(crema))
          ..add(const VideoEditorFilterSettingsToggled(open: true));
        await tester.pumpAndSettle();

        expect(find.byType(VideoEditorFilterSettingsPanel), findsOneWidget);
        expect(find.byType(SliverGrid), findsNothing);

        bloc.add(const VideoEditorFilterSettingsToggled(open: false));
        await tester.pumpAndSettle();

        expect(find.byType(VideoEditorFilterSettingsPanel), findsNothing);
        expect(tile(crema.name), findsOneWidget);
      });

      testWidgets('opens at the category of the filter an edit starts on', (
        tester,
      ) async {
        usePhoneSize(tester);
        final ruby = editorFilterNamed('Ruby')!;
        final widget = buildWidget();
        bloc.add(
          VideoEditorFilterSessionStarted(
            filterId: 'filter-1',
            filter: EditedFilter(preset: ruby),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(widget);
        await tester.pumpAndSettle();

        expect(highlighted(tester), EditorFilterCategory.tints);
        expect(tile(ruby.name), findsOneWidget);
      });
    });

    group('favorites', () {
      final favoritesLabel = l10n.videoEditorEffectCategoryFavorites;
      final natural = EditorFilterCategory.natural.filters;

      Finder favoritesTab() => find.descendant(
        of: find.byType(TabBar),
        matching: find.text(favoritesLabel),
      );

      Finder favoritesTitle() => find.descendant(
        of: find.byType(SliverToBoxAdapter, skipOffstage: false),
        matching: find.text(favoritesLabel, skipOffstage: false),
        skipOffstage: false,
      );

      Finder favoriteBadges() => find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.starFill,
      );

      int highlightedTab(WidgetTester tester) =>
          tester.widget<TabBar>(find.byType(TabBar)).controller!.index;

      testWidgets('show no tab or section while there is none', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());

        expect(favoritesTab(), findsNothing);
        expect(favoritesTitle(), findsNothing);
        expect(highlighted(tester), EditorFilterCategory.natural);
      });

      testWidgets('lead the categories under a tab of their own, in the order '
          'they were added', (tester) async {
        usePhoneSize(tester);
        await favorites.toggleFavorite('Ruby');
        await favorites.toggleFavorite('Crema');
        await tester.pumpWidget(buildWidget());

        expect(
          tester.getRect(favoritesTab()).right,
          lessThanOrEqualTo(
            tester.getRect(tab(EditorFilterCategory.natural)).left,
          ),
        );
        expect(highlightedTab(tester), 0);
        final ruby = tester.getRect(tile('Ruby').first);
        final crema = tester.getRect(tile('Crema').first);
        expect(ruby.top, crema.top);
        expect(ruby.right, lessThanOrEqualTo(crema.left));
        expect(
          ruby.top,
          greaterThanOrEqualTo(tester.getRect(favoritesTitle()).bottom),
        );
        expect(
          ruby.bottom,
          lessThanOrEqualTo(
            tester.getRect(header(EditorFilterCategory.natural)).top,
          ),
        );
      });

      testWidgets('pressing and holding a tile stars its filter without '
          'picking it, and doing it again unstars it, with a snack bar each '
          'time and the tile where it was', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        final name = natural[1].name;
        final added = l10n.videoEditorEffectAddedToFavorites(name);
        final removed = l10n.videoEditorEffectRemovedFromFavorites(name);
        final before = tester.getRect(tile(name));

        await tester.longPress(tile(name));
        await tester.pumpAndSettle();

        expect(favorites.state.favorites, [natural[1]]);
        expect(bloc.state.selectedFilter, isNull);
        expect(tester.getRect(tile(name).last), before);
        expect(favoritesTab(), findsOneWidget);
        // The tab of the section the grid shows, now after Favorites.
        expect(highlightedTab(tester), 1);
        expect(favoriteBadges(), findsWidgets);
        expect(find.text(added), findsOneWidget);

        await tester.longPress(tile(name).last);
        await tester.pumpAndSettle();

        expect(favorites.state.favorites, isEmpty);
        expect(tester.getRect(tile(name)), before);
        expect(favoritesTab(), findsNothing);
        expect(favoriteBadges(), findsNothing);
        expect(find.text(removed), findsOneWidget);
        expect(find.text(added), findsNothing);
      });

      testWidgets('tapping one picks its filter', (tester) async {
        usePhoneSize(tester);
        await favorites.toggleFavorite('Ruby');
        await tester.pumpWidget(buildWidget());

        await tester.tap(tile('Ruby').first);
        await tester.pumpAndSettle();

        expect(bloc.state.selectedFilter?.name, 'Ruby');
        expect(
          tester.widget<CustomScrollView>(grid()).controller!.offset,
          0,
        );
      });

      testWidgets('are found once by the search', (tester) async {
        usePhoneSize(tester);
        await favorites.toggleFavorite('Ruby');
        await tester.pumpWidget(buildWidget());

        await tester.tap(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIconButton &&
                widget.semanticLabel == l10n.videoEditorFilterSearchHint,
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'ruby');
        await tester.pumpAndSettle();

        expect(tile('Ruby'), findsOneWidget);
      });
    });

    group('search', () {
      Finder headerButton(String label) => find.byWidgetPredicate(
        (widget) => widget is DivineIconButton && widget.semanticLabel == label,
      );

      Finder field() => find.descendant(
        of: find.byType(DivineSearchBar),
        matching: find.byType(TextField),
      );

      /// The tiles the grid shows, by name.
      List<String> shownTiles(WidgetTester tester) => [
        for (final tile in tester.widgetList<VideoEditorCategoryPickerTile>(
          find.descendant(
            of: find.byType(SliverGrid),
            matching: find.byType(VideoEditorCategoryPickerTile),
          ),
        ))
          tile.label,
      ];

      Future<void> openSearch(WidgetTester tester) async {
        await tester.tap(headerButton(l10n.videoEditorFilterSearchHint));
        await tester.pumpAndSettle();
      }

      Future<void> search(WidgetTester tester, String query) async {
        await tester.enterText(field(), query);
        await tester.pumpAndSettle();
      }

      testWidgets('the search button opens a focused field in place of the '
          'tabs, and the grid keeps every category until something is typed', (
        tester,
      ) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());

        await openSearch(tester);

        expect(find.byType(TabBar), findsNothing);
        expect(field(), findsOneWidget);
        expect(tester.testTextInput.isVisible, isTrue);
        // On stage, so not hidden behind what a search found.
        expect(
          find.descendant(
            of: find.byType(SliverToBoxAdapter),
            matching: find.text(
              categoryLabels[EditorFilterCategory.natural]!,
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('the field slides in as the header grows to fit it, and '
          'out again as the search closes', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        double gridTop() => tester.getTopLeft(grid()).dy;
        final closedTop = gridTop();

        await tester.tap(headerButton(l10n.videoEditorFilterSearchHint));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final halfwayTop = gridTop();
        expect(find.byType(TabBar), findsOneWidget);
        expect(field(), findsOneWidget);
        expect(halfwayTop, greaterThan(closedTop));

        await tester.pumpAndSettle();
        final openTop = gridTop();
        expect(openTop, greaterThan(halfwayTop));
        expect(find.byType(TabBar), findsNothing);

        await tester.tap(headerButton(l10n.videoEditorPickerSearchClose));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(TabBar), findsOneWidget);
        expect(field(), findsOneWidget);
        expect(gridTop(), inExclusiveRange(closedTop, openTop));

        await tester.pumpAndSettle();
        expect(field(), findsNothing);
        expect(gridTop(), closedTop);
      });

      testWidgets('the search button keeps a 48 by 48 tap target', (
        tester,
      ) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());

        final tapTarget = tester.getSize(
          find.descendant(
            of: headerButton(l10n.videoEditorFilterSearchHint),
            matching: find.byType(InkWell),
          ),
        );

        expect(tapTarget.width, greaterThanOrEqualTo(48));
        expect(tapTarget.height, greaterThanOrEqualTo(48));
      });

      testWidgets('puts the field in place of the tabs at once when motion '
          'is reduced', (tester) async {
        usePhoneSize(tester);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpWidget(buildWidget());

        await tester.tap(headerButton(l10n.videoEditorFilterSearchHint));
        await tester.pump();

        expect(find.byType(TabBar), findsNothing);
        expect(field(), findsOneWidget);
      });

      testWidgets('scrolling the grid, or what the search found, leaves the '
          'keyboard up', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await openSearch(tester);
        double offset() =>
            tester.widget<CustomScrollView>(grid()).controller!.offset;

        await scrollGridBy(tester, -200);
        expect(offset(), greaterThan(0));
        expect(tester.testTextInput.isVisible, isTrue);

        await search(tester, 'a');
        await scrollGridBy(tester, -100);
        expect(offset(), greaterThan(0));
        expect(tester.testTextInput.isVisible, isTrue);
      });

      testWidgets('a drag that comes back to where it began leaves the '
          'keyboard up', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await openSearch(tester);

        final gesture = await tester.startGesture(tester.getCenter(grid()));
        await gesture.moveBy(const Offset(0, -100));
        await tester.pump();
        await gesture.moveBy(const Offset(0, 100));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(tester.testTextInput.isVisible, isTrue);
      });

      testWidgets('shows only the filter a misspelled name finds', (
        tester,
      ) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await openSearch(tester);

        await search(tester, 'clarendn');

        expect(shownTiles(tester), [PresetFilters.clarendon.name]);
        expect(find.byType(SliverToBoxAdapter), findsNothing);
      });

      testWidgets("finds a category's filters by its name", (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await openSearch(tester);

        await search(tester, l10n.videoEditorFilterCategoryTints);

        expect(shownTiles(tester), [
          for (final filter in EditorFilterCategory.tints.filters) filter.name,
        ]);
      });

      testWidgets('says so when nothing matches', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await openSearch(tester);

        await search(tester, 'zzzzzz');

        expect(
          find.text(l10n.videoEditorFilterSearchNoResults),
          findsOneWidget,
        );
        expect(shownTiles(tester), isEmpty);
      });

      testWidgets('tapping a filter it found picks it, puts the keyboard down '
          'and keeps the search', (
        tester,
      ) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await openSearch(tester);
        await search(tester, 'ruby');

        await tester.tap(tile('Ruby'));
        await tester.pumpAndSettle();

        expect(bloc.state.selectedFilter?.name, 'Ruby');
        expect(
          tester.getSemantics(find.bySemanticsLabel('Ruby')),
          isSemantics(isSelected: true, isButton: true),
        );
        expect(shownTiles(tester), ['Ruby']);
        // Out of the way of the preview the pick shows on.
        expect(tester.testTextInput.isVisible, isFalse);
      });

      testWidgets('closing the search puts the tabs back, and the grid where '
          'it was left', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await scrollGridBy(tester, -300);
        double gridOffset() =>
            tester.widget<CustomScrollView>(grid()).controller!.offset;
        final scrolled = gridOffset();
        final category = highlighted(tester);
        expect(scrolled, greaterThan(0));

        await openSearch(tester);
        await search(tester, 'ruby');
        await tester.tap(headerButton(l10n.videoEditorPickerSearchClose));
        await tester.pumpAndSettle();

        expect(find.byType(DivineSearchBar), findsNothing);
        expect(find.byType(TabBar), findsOneWidget);
        expect(highlighted(tester), category);
        expect(gridOffset(), scrolled);
        expect(tester.testTextInput.isVisible, isFalse);
      });

      testWidgets("outlasts a picked filter's settings", (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await openSearch(tester);
        await search(tester, 'crema');
        await tester.tap(tile('Crema'));
        await tester.pumpAndSettle();

        bloc.add(const VideoEditorFilterSettingsToggled(open: true));
        await tester.pumpAndSettle();
        expect(find.byType(VideoEditorFilterSettingsPanel), findsOneWidget);
        bloc.add(const VideoEditorFilterSettingsToggled(open: false));
        await tester.pumpAndSettle();

        expect(tester.widget<TextField>(field()).controller?.text, 'crema');
        expect(shownTiles(tester), ['Crema']);
      });
    });

    group('previews', () {
      for (final thumbnailPath in [null, '']) {
        testWidgets('show nothing while the first clip has no thumbnail '
            '(${thumbnailPath == null ? 'null' : 'empty'} path)', (
          tester,
        ) async {
          usePhoneSize(tester);
          final clip = DivineVideoClip(
            id: 'clip-1',
            video: EditorVideo.file('/documents/clip-1.mp4'),
            duration: const Duration(seconds: 2),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            thumbnailPath: thumbnailPath,
          );
          await tester.pumpWidget(buildWidget(clips: [clip]));

          expect(find.byType(FilteredWidget), findsNothing);
          expect(find.byType(VideoEditorCategoryPickerTile), findsWidgets);
        });
      }

      testWidgets("show each tile's filter over the applied tune and blur, "
          "on the first clip's thumbnail", (tester) async {
        usePhoneSize(tester);
        final tune = [
          TuneAdjustmentMatrix(
            id: 'brightness',
            value: 0.2,
            matrix: ColorFilterAddons.brightness(0.2),
          ),
        ];
        final stateManager = _MockStateManager();
        when(() => stateManager.activeTuneAdjustments).thenReturn(tune);
        when(() => stateManager.activeBlur).thenReturn(3);
        final editor = _MockProImageEditorState();
        when(() => editor.stateManager).thenReturn(stateManager);
        final clip = DivineVideoClip(
          id: 'clip-1',
          video: EditorVideo.file('/documents/clip-1.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: '/documents/clip-1.jpg',
        );
        final filter = EditorFilterCategory.natural.filters[1];
        await tester.pumpWidget(buildWidget(editor: editor, clips: [clip]));

        final preview = tester.widget<FilteredWidget>(
          find.descendant(
            of: find.ancestor(
              of: tile(filter.name),
              matching: find.byType(VideoEditorCategoryPickerTile),
            ),
            matching: find.byType(FilteredWidget),
          ),
        );
        expect(preview.filters, same(filter.filters));
        expect(preview.tuneAdjustments, same(tune));
        expect(preview.blurFactor, 3);
        expect(preview.image?.file?.path, clip.thumbnailPath);
      });
    });
  });
}
