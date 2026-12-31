import 'dart:math';
import 'dart:typed_data';

import 'package:divine_ui/divine_ui.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/blocs/video_editor/effect_shortcuts/effect_shortcuts_cubit.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/handheld_sway.dart';
import 'package:openvine/models/video_editor/heartbeat_pulse.dart';
import 'package:openvine/models/video_editor/ready_made_effect_style.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/models/video_editor/slow_zoom.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/repositories/effect_shortcuts_repository.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effect_settings_panel.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_bottom_bar.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_picker.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, VideoEffectPreview, VideoEffectType;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/fake_effect_catalog.dart';
import '../../../helpers/image_picker_stub.dart';

/// One clip whose thumbnail is at [thumbnailPath].
class _Clip extends ClipManagerNotifier {
  _Clip(this.thumbnailPath);

  final String thumbnailPath;

  @override
  ClipManagerState build() => ClipManagerState(
    clips: [
      DivineVideoClip(
        id: 'clip',
        video: EditorVideo.file('/no/such/clip.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime(2026, 12, 2),
        thumbnailPath: thumbnailPath,
        targetAspectRatio: model.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      ),
    ],
  );
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoEditorEffectsBottomBar, () {
    late VideoEditorEffectsCubit cubit;
    late EffectShortcutsCubit shortcuts;
    late VideoEditorAudioVisualizerCubit visualizer;
    late FakeEffectCatalog effectCatalog;
    late FakeShaderCheck shaderCheck;
    late EffectCatalogCubit catalogCubit;

    setUp(() async {
      effectCatalog = FakeEffectCatalog();
      shaderCheck = FakeShaderCheck();
      catalogCubit = EffectCatalogCubit(
        repository: effectCatalog,
        shaderCheck: shaderCheck,
      );
      cubit = VideoEditorEffectsCubit()..startEditing();
      visualizer = VideoEditorAudioVisualizerCubit();
      SharedPreferences.setMockInitialValues({});
      shortcuts = EffectShortcutsCubit(
        repository: EffectShortcutsRepository(
          await SharedPreferences.getInstance(),
        ),
      );
    });
    tearDown(() async {
      await cubit.close();
      await shortcuts.close();
      await visualizer.close();
      await catalogCubit.close();
    });

    /// [navigationBarHeight] is the system navigation bar the bar reaches
    /// under, set inside the Scaffold, which adjusts the padding it hands its
    /// body.
    Widget buildWidget({
      double textScale = 1,
      double navigationBarHeight = 0,
      bool reduceMotion = false,
      String? thumbnailPath,
    }) {
      return ProviderScope(
        overrides: [
          if (thumbnailPath != null)
            clipManagerProvider.overrideWith(() => _Clip(thumbnailPath)),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(textScale),
                  viewPadding: EdgeInsets.only(bottom: navigationBarHeight),
                  disableAnimations: reduceMotion,
                ),
                child: Align(
                  alignment: .bottomCenter,
                  child: MultiBlocProvider(
                    providers: [
                      BlocProvider.value(value: cubit),
                      BlocProvider.value(value: shortcuts),
                      BlocProvider.value(value: visualizer),
                      BlocProvider.value(value: catalogCubit),
                    ],
                    child: const VideoEditorEffectsBottomBar(),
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
      EditorEffectCategory.retro: l10n.videoEditorEffectCategoryRetro,
      EditorEffectCategory.art: l10n.videoEditorEffectCategoryArt,
      EditorEffectCategory.glitch: l10n.videoEditorEffectCategoryGlitch,
      EditorEffectCategory.distort: l10n.videoEditorEffectCategoryDistort,
      EditorEffectCategory.light: l10n.videoEditorEffectCategoryLight,
      EditorEffectCategory.motion: l10n.videoEditorEffectCategoryMotion,
      EditorEffectCategory.time: l10n.videoEditorEffectCategoryTime,
      EditorEffectCategory.particles: l10n.videoEditorEffectCategoryParticles,
      EditorEffectCategory.looks: l10n.videoEditorEffectCategoryLooks,
      EditorEffectCategory.intro: l10n.videoEditorEffectCategoryIntro,
      EditorEffectCategory.outro: l10n.videoEditorEffectCategoryOutro,
    };

    Finder grid() => find.byType(CustomScrollView);

    Finder tab(EditorEffectCategory category) => find.descendant(
      of: find.byType(TabBar),
      matching: find.text(categoryLabels[category]!),
    );

    // Titles and tiles can share a name: the Glitch section holds the Glitch
    // effect.
    // Offstage too: a title just scrolled out above the grid is still laid
    // out, and the scroll test measures it there.
    Finder header(EditorEffectCategory category) => find.descendant(
      of: find.byType(SliverToBoxAdapter, skipOffstage: false),
      matching: find.text(categoryLabels[category]!, skipOffstage: false),
      skipOffstage: false,
    );

    Finder tile(String label) => find.descendant(
      of: find.byType(SliverGrid),
      matching: find.text(label),
    );

    int highlightedTab(WidgetTester tester) =>
        tester.widget<TabBar>(find.byType(TabBar)).controller!.index;

    /// A Favorites tab comes first, before the categories, once there is a
    /// favorite.
    bool isTabHighlighted(WidgetTester tester, EditorEffectCategory category) =>
        highlightedTab(tester) ==
        (shortcuts.state.favorites.isEmpty ? 0 : 1) + category.index;

    bool isFavoritesTabHighlighted(WidgetTester tester) =>
        highlightedTab(tester) == 0;

    /// The shadow is the fading gradient; the search button fades too.
    bool tabsCastShadow(WidgetTester tester) =>
        tester
            .widget<AnimatedOpacity>(
              find.descendant(
                of: find.byType(VideoEditorEffectsBottomBar),
                matching: find.byWidgetPredicate(
                  (widget) =>
                      widget is AnimatedOpacity && widget.child is DecoratedBox,
                ),
              ),
            )
            .opacity ==
        1;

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

    Future<void> tapTab(
      WidgetTester tester,
      EditorEffectCategory category,
    ) async {
      await tester.ensureVisible(tab(category));
      await tester.pumpAndSettle();
      await tester.tap(tab(category));
      await tester.pumpAndSettle();
    }

    testWidgets('tapping a category scrolls to its section, highlights it and '
        'shows its effects under its title', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(buildWidget());
      final context = tester.element(find.byType(VideoEditorEffectsBottomBar));
      final gridRect = tester.getRect(grid());

      for (final category in EditorEffectCategory.values) {
        await tapTab(tester, category);

        expect(isTabHighlighted(tester, category), isTrue);
        for (final other in EditorEffectCategory.values) {
          if (other != category) {
            expect(isTabHighlighted(tester, other), isFalse);
          }
        }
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
        final next = nextIndex < EditorEffectCategory.values.length
            ? header(EditorEffectCategory.values[nextIndex])
            : null;
        for (final type in category.types) {
          final label = videoEffectLabel(context, type);
          if (!tester.any(tile(label)) ||
              tester.getRect(tile(label)).center.dy > gridRect.bottom) {
            // A section taller than the grid, as the particles' is on this
            // phone, shows the rest of its effects as it scrolls on: it fills
            // the grid down to its bottom.
            expect(
              next != null &&
                  tester.any(next) &&
                  tester.getRect(next).top < gridRect.bottom,
              isFalse,
              reason: label,
            );
            continue;
          }
          final rect = tester.getRect(tile(label));
          expect(gridRect.contains(rect.center), isTrue, reason: label);
          expect(rect.top, greaterThanOrEqualTo(title.bottom), reason: label);
          if (next != null && tester.any(next)) {
            expect(
              rect.bottom,
              lessThanOrEqualTo(tester.getRect(next).top),
              reason: label,
            );
          }
        }
      }
    });

    testWidgets('makes every category a full-size tap target', (tester) async {
      await tester.pumpWidget(buildWidget());

      for (final category in EditorEffectCategory.values) {
        final target = find
            .ancestor(of: tab(category), matching: find.byType(InkWell))
            .first;
        expect(
          tester.getSize(target).height,
          greaterThanOrEqualTo(kMinInteractiveDimension),
          reason: category.name,
        );
      }
    });

    testWidgets('jumps to a tapped category at once when the system asks '
        'for reduced motion', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(buildWidget(reduceMotion: true));
      final gridTop = tester.getRect(grid()).top;
      await tester.ensureVisible(tab(EditorEffectCategory.light));
      await tester.pumpAndSettle();

      await tester.tap(tab(EditorEffectCategory.light));
      await tester.pump();

      expect(
        tester.getRect(header(EditorEffectCategory.light)).top - gridTop,
        inInclusiveRange(0, 10),
      );
    });

    testWidgets('follows the scroll again once the user scrolls after a tap, '
        'up to the last section at the end', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(buildWidget());
      await tapTab(tester, EditorEffectCategory.glitch);

      await tester.drag(grid(), const Offset(0, -5000));
      await tester.pumpAndSettle();
      expect(
        isTabHighlighted(tester, EditorEffectCategory.values.last),
        isTrue,
      );

      await tester.drag(grid(), const Offset(0, 5000));
      await tester.pumpAndSettle();
      expect(
        isTabHighlighted(tester, EditorEffectCategory.values.first),
        isTrue,
      );
    });

    testWidgets('scrolling the grid highlights the section at its top, and '
        'the tabs cast a shadow on the effects under them', (
      tester,
    ) async {
      usePhoneSize(tester);
      await tester.pumpWidget(buildWidget());
      final gridTop = tester.getRect(grid()).top;
      expect(tabsCastShadow(tester), isFalse);

      for (var i = 0; i < 30; i++) {
        if (tester.getRect(header(EditorEffectCategory.glitch)).top <=
            gridTop) {
          break;
        }
        await scrollGridBy(tester, -40);
      }
      expect(
        tester.getRect(header(EditorEffectCategory.glitch)).top,
        lessThanOrEqualTo(gridTop),
      );
      expect(isTabHighlighted(tester, EditorEffectCategory.glitch), isTrue);
      expect(tabsCastShadow(tester), isTrue);

      await tester.drag(grid(), const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(
        isTabHighlighted(tester, EditorEffectCategory.values.first),
        isTrue,
      );
      expect(isTabHighlighted(tester, EditorEffectCategory.glitch), isFalse);
      expect(tabsCastShadow(tester), isFalse);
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

      final highlighted = [highlightedTab(tester)];
      while (position.pixels < position.maxScrollExtent) {
        await scrollGridBy(tester, -20);
        final current = highlightedTab(tester);
        if (current != highlighted.last) highlighted.add(current);
      }

      expect(highlighted, [
        for (var tab = 0; tab < EditorEffectCategory.values.length; tab++) tab,
      ]);
    });

    for (final (type, label) in [
      (EditorEffectType.tiltShift, l10n.videoEditorEffectTiltShift),
      // The picker opens at the start of the effect's section, and the
      // particles' section is taller than the grid: an effect from its first
      // rows.
      (EditorEffectType.butterflies, l10n.videoEditorEffectButterflies),
    ]) {
      testWidgets('opening on a timeline "$label" effect starts at its '
          'section', (tester) async {
        usePhoneSize(tester);
        cubit
          ..syncApplied([
            EditorVideoEffect.of(id: 'edited', type: type, intensity: 1),
          ])
          ..startEditing(effectId: 'edited');

        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(isTabHighlighted(tester, type.category), isTrue);
        final tabRect = tester.getRect(tab(type.category));
        expect(tabRect.left, greaterThanOrEqualTo(0));
        expect(tabRect.right, lessThanOrEqualTo(402));
        final gridRect = tester.getRect(grid());
        expect(gridRect.contains(tester.getCenter(tile(label))), isTrue);
      });
    }

    testWidgets('scrolls on under the system navigation bar, and lets the '
        'last row clear it', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(buildWidget(navigationBarHeight: 48));

      final bar = find.byType(VideoEditorEffectsBottomBar);
      expect(
        tester.getSize(bar).height,
        moreOrLessEquals(
          VideoEditorEffectsBottomBar.heightOf(tester.element(bar)) + 48,
        ),
      );
      expect(tester.getRect(grid()).bottom, 600);
      await tester.drag(grid(), const Offset(0, -5000));
      await tester.pumpAndSettle();
      final lastRowBottom = [
        for (final type in EditorEffectCategory.values.last.types)
          tester
              .getRect(
                tile(
                  videoEffectLabel(
                    tester.element(find.byType(VideoEditorEffectsBottomBar)),
                    type,
                  ),
                ),
              )
              .bottom,
      ].reduce(max);
      expect(lastRowBottom, lessThanOrEqualTo(600 - 48));
    });

    testWidgets('tapping an effect picks it', (tester) async {
      await tester.pumpWidget(buildWidget());

      await tester.tap(tile(l10n.videoEditorEffectVhs));
      expect(cubit.state.selectedType?.builtIn, VideoEffectType.vhs);

      await tester.tap(tile(l10n.videoEditorEffectCrt));
      expect(cubit.state.selectedType?.builtIn, VideoEffectType.crt);
    });

    group('search', () {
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

      Future<void> search(WidgetTester tester, String query) async {
        await tester.tap(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIconButton &&
                widget.semanticLabel == l10n.videoEditorEffectSearchHint,
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.descendant(
            of: find.byType(DivineSearchBar),
            matching: find.byType(TextField),
          ),
          query,
        );
        await tester.pumpAndSettle();
      }

      testWidgets('finds an effect by its name, misspelled, and picks it', (
        tester,
      ) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());

        await search(tester, 'kaleidoskop');
        expect(shownTiles(tester), [l10n.videoEditorEffectKaleidoscope]);

        await tester.tap(tile(l10n.videoEditorEffectKaleidoscope));
        expect(
          cubit.state.selectedType?.builtIn,
          VideoEffectType.kaleidoscope,
        );
      });

      testWidgets("finds a category's effects by its name, in picker "
          'order', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        final context = tester.element(
          find.byType(VideoEditorEffectsBottomBar),
        );
        final outros = [
          for (final type in EditorEffectCategory.outro.types)
            videoEffectLabel(context, type),
        ];

        await search(tester, l10n.videoEditorEffectCategoryOutro);

        final shown = shownTiles(tester);
        expect(shown, isNotEmpty);
        expect(shown, outros.take(shown.length));
      });

      testWidgets('finds an effect once, though it is also a favorite', (
        tester,
      ) async {
        usePhoneSize(tester);
        const kaleidoscope = EditorEffectType.builtIn(
          VideoEffectType.kaleidoscope,
        );
        await shortcuts.toggleFavorite(kaleidoscope);
        await tester.pumpWidget(buildWidget());
        expect(shortcuts.state.favorites, [kaleidoscope]);

        await search(tester, 'kaleidoscope');

        expect(shownTiles(tester), [l10n.videoEditorEffectKaleidoscope]);
      });
    });

    testWidgets('shows the settings of the picked effect while they are open, '
        'and the picker where it was left once they close', (tester) async {
      usePhoneSize(tester);
      await tester.pumpWidget(buildWidget());
      cubit.selectType(EditorEffectType.shockwave);
      await tester.pumpAndSettle();
      await tapTab(tester, EditorEffectCategory.distort);
      final headerTop = tester
          .getTopLeft(header(EditorEffectCategory.distort))
          .dy;

      cubit.setSettingsOpen(open: true);
      await tester.pumpAndSettle();

      expect(find.byType(VideoEditorEffectSettingsPanel), findsOneWidget);
      expect(find.byType(SliverGrid), findsNothing);

      cubit.setSettingsOpen(open: false);
      await tester.pumpAndSettle();

      expect(find.byType(VideoEditorEffectSettingsPanel), findsNothing);
      expect(isTabHighlighted(tester, EditorEffectCategory.distort), isTrue);
      expect(
        tester.getTopLeft(header(EditorEffectCategory.distort)).dy,
        headerTop,
      );
    });

    group('a picked effect', () {
      const navigationBarHeight = 48.0;
      const navigationBarTop = 600 - navigationBarHeight;

      /// The whole tile of the effect named [label], not only its name.
      Finder wholeTile(String label) => find
          .ancestor(of: tile(label), matching: find.byType(GestureDetector))
          .first;

      /// The name of the first effect whose tile the navigation bar cuts,
      /// once the grid is scrolled a little where a section's title or the
      /// gap between two rows lies under the bar's edge instead.
      Future<String> tileUnderNavigationBar(WidgetTester tester) async {
        final context = tester.element(
          find.byType(VideoEditorEffectsBottomBar),
        );
        final labels = [
          for (final type in EditorEffectType.values)
            videoEffectLabel(context, type),
        ];
        for (var nudge = 0; nudge < 4; nudge++) {
          for (final label in labels) {
            if (!tester.any(tile(label))) continue;
            final rect = tester.getRect(wholeTile(label));
            if (rect.top < navigationBarTop && rect.bottom > navigationBarTop) {
              return label;
            }
          }
          await scrollGridBy(tester, -24);
        }
        fail('No tile lies under the navigation bar');
      }

      testWidgets('scrolls fully clear of the system navigation bar', (
        tester,
      ) async {
        usePhoneSize(tester);
        await tester.pumpWidget(
          buildWidget(navigationBarHeight: navigationBarHeight),
        );
        final label = await tileUnderNavigationBar(tester);
        final before = tester.getRect(wholeTile(label));

        await tester.tapAt(
          Offset(before.center.dx, (before.top + navigationBarTop) / 2),
        );
        await tester.pumpAndSettle();

        expect(cubit.state.selectedType, isNotNull);
        expect(
          tester.getRect(wholeTile(label)).bottom,
          moreOrLessEquals(navigationBarTop),
        );
      });

      testWidgets('does not pull the grid back once the user scrolls it '
          'away', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await tester.tap(tile(l10n.videoEditorEffectVhs));
        await tester.pumpAndSettle();

        // Scrolling under the tabs rebuilds the grid with VHS still picked.
        await scrollGridBy(
          tester,
          tester.getRect(grid()).top -
              tester.getRect(wholeTile(l10n.videoEditorEffectVhs)).top -
              20,
        );

        expect(tabsCastShadow(tester), isTrue);
        expect(
          tester.getRect(wholeTile(l10n.videoEditorEffectVhs)).top,
          lessThan(tester.getRect(grid()).top),
        );
      });
    });

    group('the effects on the video', () {
      const vhs = EditorEffectType.builtIn(VideoEffectType.vhs);
      final title = find.text(l10n.videoEditorEffectCategoryOnVideo);

      Finder checks() => find.byWidgetPredicate(
        (widget) => widget is DivineIcon && widget.icon == .check,
      );

      testWidgets('are not listed while there is none', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());

        expect(title, findsNothing);
      });

      testWidgets('lead the list, and a tap switches one off and on again', (
        tester,
      ) async {
        usePhoneSize(tester);
        cubit
          ..syncApplied([
            for (final id in ['a', 'b'])
              EditorVideoEffect.of(id: id, type: vhs, intensity: 1),
          ])
          ..startEditing();
        await tester.pumpWidget(buildWidget());

        expect(title, findsOneWidget);
        // Two of a kind are one tile, before the one in its category.
        expect(checks(), findsOneWidget);
        final onVideo = tile(l10n.videoEditorEffectVhs).first;

        await tester.tap(onVideo);
        await tester.pumpAndSettle();
        expect(cubit.state.switchedOff, {vhs});
        expect(cubit.state.selectedType, isNull);
        expect(checks(), findsNothing);

        await tester.tap(onVideo);
        await tester.pumpAndSettle();
        expect(cubit.state.switchedOff, isEmpty);
        expect(checks(), findsOneWidget);
      });
    });

    group('the looks of the effect catalog', () {
      const sunset = EditorEffectType.custom('divine.remoteLook.sunset');

      /// The names of the tiles in the grid, further down included.
      Future<List<String>> looksShown(WidgetTester tester) async {
        await tapTab(tester, EditorEffectCategory.looks);
        final shown = <String>{};
        for (var i = 0; i < 6; i++) {
          shown.addAll(
            tester
                .widgetList<VideoEditorCategoryPickerTile>(
                  find.descendant(
                    of: find.byType(SliverGrid),
                    matching: find.byType(VideoEditorCategoryPickerTile),
                  ),
                )
                .map((tile) => tile.label),
          );
          await scrollGridBy(tester, -60);
        }
        return shown.toList();
      }

      Future<void> showCatalog(List<CatalogLook> looks) {
        effectCatalog.stored = EffectCatalog(revision: 1, looks: looks);
        return catalogCubit.loadStored();
      }

      testWidgets('are offered among the looks while the catalog lists them', (
        tester,
      ) async {
        usePhoneSize(tester);
        await showCatalog([
          catalogLook(),
          catalogLook(
            id: 'divine.remoteLook.old',
            state: CatalogEntryState.retired,
            names: const {'en': 'Old one'},
          ),
        ]);
        await tester.pumpWidget(buildWidget());

        final shown = await looksShown(tester);

        expect(shown, contains('Sunset'));
        expect(shown, isNot(contains('Old one')));
        expect(
          shown.indexOf('Sunset'),
          greaterThan(shown.indexOf(l10n.videoEditorEffectTealOrange)),
        );
      });

      testWidgets('are picked in the version the catalog offers', (
        tester,
      ) async {
        usePhoneSize(tester);
        await showCatalog([catalogLook(version: 4)]);
        await shortcuts.toggleFavorite(sunset);
        await tester.pumpWidget(buildWidget());

        await tester.tap(tile('Sunset').first);
        await tester.pumpAndSettle();

        expect(cubit.state.selection?.type, sunset);
        expect(
          cubit.state.selection?.remoteLook,
          RemoteLook(version: 4, tableHash: 'a' * 64),
        );
      });

      testWidgets('leave the recent and favorite effects with the catalog', (
        tester,
      ) async {
        usePhoneSize(tester);
        await shortcuts.toggleFavorite(sunset);
        await shortcuts.recordUse(sunset);
        await showCatalog([catalogLook(state: CatalogEntryState.retired)]);
        await tester.pumpWidget(buildWidget());

        expect(tile('Sunset'), findsNothing);
        expect(
          find.text(l10n.videoEditorEffectCategoryFavorites),
          findsNothing,
        );
      });
    });

    group('the shader effects of the effect catalog', () {
      final spec = shaderSpec();
      final shader = RemoteShader.of(spec)!;
      final type = EditorEffectType.shader(honeycombId, shader);

      Future<void> showCatalog({ShaderSpec? spec}) async {
        final effect = catalogShader(spec: spec);
        effectCatalog
          ..stored = EffectCatalog(
            revision: 1,
            looks: const [],
            shaders: [effect],
          )
          ..files[RemoteShader.of(effect.spec)!.textHash] = '/looks/honeycomb';
        await catalogCubit.loadStored();
        await catalogCubit.prepareShaders();
      }

      testWidgets('are offered in their category, by the name in the '
          'catalog', (tester) async {
        usePhoneSize(tester);
        await showCatalog();
        await tester.pumpWidget(buildWidget());

        await tapTab(tester, EditorEffectCategory.art);
        for (var i = 0; i < 6 && tile('Honeycomb').evaluate().isEmpty; i++) {
          await scrollGridBy(tester, -60);
        }

        expect(tile('Honeycomb'), findsOneWidget);
      });

      testWidgets('are not offered until this device was found able to draw '
          'them', (tester) async {
        usePhoneSize(tester);
        final favorites = find.text(l10n.videoEditorEffectCategoryFavorites);
        await shortcuts.toggleFavorite(type);
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();
        expect(favorites, findsNothing);

        await showCatalog();
        await tester.pumpAndSettle();

        expect(favorites, findsWidgets);
      });

      testWidgets('are picked in the version the catalog offers, with their '
          'settings', (tester) async {
        usePhoneSize(tester);
        await showCatalog(spec: shaderSpec(version: 4));
        await shortcuts.toggleFavorite(type);
        await tester.pumpWidget(buildWidget());

        await tester.tap(tile('Honeycomb').first);
        await tester.pumpAndSettle();

        final selection = cubit.state.selection!;
        expect(selection.type, type);
        expect(selection.type.remoteShader!.spec.version, 4);
        expect(cubit.state.hasSettings, isTrue);
        expect(selection.custom!.params['size'], 0.5);
      });

      Finder drawnTile() => find.descendant(
        of: find.ancestor(
          of: tile('Honeycomb').first,
          matching: find.byType(VideoEditorCategoryPickerTile),
        ),
        matching: find.byWidgetPredicate(
          (widget) => widget is Image && widget.image is MemoryImage,
        ),
      );

      testWidgets('show the effect on the first clip once it is drawn, and '
          'the plain clip until then', (tester) async {
        usePhoneSize(tester);
        await showCatalog();
        await shortcuts.toggleFavorite(type);
        Widget pickerOn(String clip) =>
            buildWidget(thumbnailPath: clip, reduceMotion: true);
        await tester.pumpWidget(pickerOn('/no/such/clip'));
        await tester.pumpAndSettle();
        expect(shaderCheck.drawn.toSet(), {
          (shader, '/looks/honeycomb', '/no/such/clip'),
        });
        expect(drawnTile(), findsNothing);

        shaderCheck.tile = Uint8List.fromList(validTestPngBytes);
        await catalogCubit.drawTile(shader, picturePath: '/no/such/clip');
        await tester.pumpAndSettle();

        expect(drawnTile(), findsOneWidget);
      });

      testWidgets('leave the clip plain under one the catalog blocks', (
        tester,
      ) async {
        usePhoneSize(tester);
        shaderCheck.tile = Uint8List.fromList(validTestPngBytes);
        effectCatalog.stored = EffectCatalog(
          revision: 1,
          looks: const [],
          shaders: [catalogShader(state: CatalogEntryState.blocked)],
        );
        // Still here from before it was blocked.
        effectCatalog.files[shader.textHash] = '/looks/honeycomb';
        await catalogCubit.loadStored();
        cubit.syncApplied([shaderEffect()]);
        await tester.pumpWidget(
          buildWidget(thumbnailPath: '/no/such/clip', reduceMotion: true),
        );
        await tester.pumpAndSettle();

        expect(tile('Honeycomb'), findsWidgets);
        expect(drawnTile(), findsNothing);
        expect(shaderCheck.drawn, isEmpty);
      });

      testWidgets('leave the clip plain once a newer catalog blocks one whose '
          'tile was drawn', (tester) async {
        usePhoneSize(tester);
        shaderCheck.tile = Uint8List.fromList(validTestPngBytes);
        await showCatalog();
        cubit.syncApplied([shaderEffect()]);
        await tester.pumpWidget(
          buildWidget(thumbnailPath: '/no/such/clip', reduceMotion: true),
        );
        await tester.pumpAndSettle();
        expect(drawnTile(), findsWidgets);

        effectCatalog.published = EffectCatalog(
          revision: 2,
          looks: const [],
          shaders: [catalogShader(state: CatalogEntryState.blocked)],
        );
        await catalogCubit.refresh();
        await tester.pumpAndSettle();

        expect(tile('Honeycomb'), findsWidgets);
        expect(drawnTile(), findsNothing);
      });
    });

    group('favorites and recent effects', () {
      const vhs = EditorEffectType.builtIn(VideoEffectType.vhs);

      Finder title(String label) => find.descendant(
        of: find.byType(SliverToBoxAdapter, skipOffstage: false),
        matching: find.text(label, skipOffstage: false),
        skipOffstage: false,
      );

      Finder tabLabel(String label) =>
          find.descendant(of: find.byType(TabBar), matching: find.text(label));

      Finder favoriteBadges() => find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.starFill,
      );

      testWidgets('show no Favorites tab or section while there is no '
          'favorite', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());

        expect(tabLabel(l10n.videoEditorEffectCategoryFavorites), findsNothing);
        expect(title(l10n.videoEditorEffectCategoryFavorites), findsNothing);
        expect(find.text(l10n.videoEditorEffectCategoryRecent), findsNothing);
        expect(highlightedTab(tester), 0);
        expect(isTabHighlighted(tester, EditorEffectCategory.retro), isTrue);
      });

      testWidgets('lead with a Favorites tab once there is a favorite', (
        tester,
      ) async {
        usePhoneSize(tester);
        await shortcuts.toggleFavorite(vhs);
        await tester.pumpWidget(buildWidget());

        expect(
          tester
              .getRect(tabLabel(l10n.videoEditorEffectCategoryFavorites))
              .right,
          lessThanOrEqualTo(
            tester.getRect(tab(EditorEffectCategory.retro)).left,
          ),
        );
        expect(isFavoritesTabHighlighted(tester), isTrue);
        final favoriteTile = tester.getRect(
          tile(l10n.videoEditorEffectVhs).first,
        );
        expect(
          favoriteTile.top,
          greaterThanOrEqualTo(
            tester
                .getRect(title(l10n.videoEditorEffectCategoryFavorites))
                .bottom,
          ),
        );
        expect(
          favoriteTile.bottom,
          lessThanOrEqualTo(
            tester.getRect(header(EditorEffectCategory.retro)).top,
          ),
        );
      });

      testWidgets('show the effects used last in one row over the favorites, '
          'the latest first, under the Favorites tab', (tester) async {
        usePhoneSize(tester);
        final used = EditorEffectCategory.art.types
            .take(EffectShortcutsRepository.maxRecent)
            .toList();
        for (final type in used.reversed) {
          await shortcuts.recordUse(type);
        }
        await shortcuts.toggleFavorite(vhs);
        await tester.pumpWidget(buildWidget());
        final context = tester.element(
          find.byType(VideoEditorEffectsBottomBar),
        );

        final recentTitle = tester.getRect(
          title(l10n.videoEditorEffectCategoryRecent),
        );
        final favoritesTitle = tester.getRect(
          title(l10n.videoEditorEffectCategoryFavorites),
        );
        final tiles = find.byType(VideoEditorCategoryPickerTile);
        final row = [
          for (var i = 0; i < tiles.evaluate().length; i++)
            if (tester.getRect(tiles.at(i)) case final rect
                when rect.top > recentTitle.bottom &&
                    rect.bottom < favoritesTitle.top)
              (rect, tester.widget<VideoEditorCategoryPickerTile>(tiles.at(i))),
        ]..sort((a, b) => a.$1.left.compareTo(b.$1.left));

        // Five fit across this phone.
        expect(row.map((tile) => tile.$2.label), [
          for (final type in used.take(5)) videoEffectLabel(context, type),
        ]);
        expect(row.map((tile) => tile.$1.top).toSet(), hasLength(1));
        expect(tabLabel(l10n.videoEditorEffectCategoryRecent), findsNothing);
        expect(isFavoritesTabHighlighted(tester), isTrue);
      });

      testWidgets("show the effects used last under the first category's "
          'tab while there is no favorite', (tester) async {
        usePhoneSize(tester);
        await shortcuts.recordUse(EditorEffectType.fisheye);
        await tester.pumpWidget(buildWidget());

        expect(
          tester.getRect(title(l10n.videoEditorEffectCategoryRecent)).bottom,
          lessThanOrEqualTo(
            tester.getRect(header(EditorEffectCategory.retro)).top,
          ),
        );
        expect(tabLabel(l10n.videoEditorEffectCategoryRecent), findsNothing);
        expect(highlightedTab(tester), 0);
      });

      testWidgets('picking a favorite leaves the grid where it is, though the '
          'effect is built further down in its category too', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        final context = tester.element(
          find.byType(VideoEditorEffectsBottomBar),
        );
        final gridBottom = tester.getRect(grid()).bottom;
        Finder wholeTile(String label) => find.ancestor(
          of: find.descendant(
            of: find.byType(SliverGrid, skipOffstage: false),
            matching: find.text(label, skipOffstage: false),
            skipOffstage: false,
          ),
          matching: find.byType(
            VideoEditorCategoryPickerTile,
            skipOffstage: false,
          ),
        );
        final hidden = EditorEffectType.values.firstWhere((type) {
          final category = wholeTile(videoEffectLabel(context, type));
          return tester.any(category) &&
              tester.getRect(category.first).top > gridBottom;
        });

        await shortcuts.toggleFavorite(hidden);
        await tester.pumpAndSettle();
        // The new Favorites section opened above the grid; scroll up to it.
        await tester.drag(grid(), const Offset(0, 2000));
        await tester.pumpAndSettle();
        await tester.tap(tile(videoEffectLabel(context, hidden)));
        await tester.pumpAndSettle();

        expect(cubit.state.selectedType, hidden);
        expect(
          tester.widget<CustomScrollView>(grid()).controller!.position.pixels,
          0,
        );
      });

      testWidgets('pressing and holding a tile stars its effect under a new '
          'Favorites tab, and doing it again unstars it, with a snack bar '
          'each time and the tile where it was', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        final added = l10n.videoEditorEffectAddedToFavorites(
          l10n.videoEditorEffectVhs,
        );
        final removed = l10n.videoEditorEffectRemovedFromFavorites(
          l10n.videoEditorEffectVhs,
        );
        final before = tester.getRect(tile(l10n.videoEditorEffectVhs));

        await tester.longPress(tile(l10n.videoEditorEffectVhs));
        await tester.pumpAndSettle();

        expect(shortcuts.state.favorites, const [vhs]);
        expect(tester.getRect(tile(l10n.videoEditorEffectVhs).last), before);
        expect(
          tabLabel(l10n.videoEditorEffectCategoryFavorites),
          findsOneWidget,
        );
        expect(isTabHighlighted(tester, EditorEffectCategory.retro), isTrue);
        expect(favoriteBadges(), findsWidgets);
        expect(find.text(added), findsOneWidget);

        await tester.longPress(tile(l10n.videoEditorEffectVhs).last);
        await tester.pumpAndSettle();

        expect(shortcuts.state.favorites, isEmpty);
        expect(tester.getRect(tile(l10n.videoEditorEffectVhs)), before);
        expect(tabLabel(l10n.videoEditorEffectCategoryFavorites), findsNothing);
        expect(favoriteBadges(), findsNothing);
        expect(find.text(removed), findsOneWidget);
        expect(find.text(added), findsNothing);
      });

      testWidgets('starring an effect further down keeps the grid and its '
          'tab where they were', (tester) async {
        usePhoneSize(tester);
        await tester.pumpWidget(buildWidget());
        await tapTab(tester, EditorEffectCategory.light);
        final context = tester.element(
          find.byType(VideoEditorEffectsBottomBar),
        );
        final label = videoEffectLabel(
          context,
          EditorEffectCategory.light.types[1],
        );
        final before = tester.getRect(tile(label));

        await tester.longPress(tile(label));
        await tester.pumpAndSettle();

        expect(shortcuts.state.favorites, [
          EditorEffectCategory.light.types[1],
        ]);
        expect(tester.getRect(tile(label).last), before);
        expect(isTabHighlighted(tester, EditorEffectCategory.light), isTrue);
      });
    });

    testWidgets('names every effect differently', (tester) async {
      await tester.pumpWidget(buildWidget());
      final context = tester.element(find.byType(VideoEditorEffectsBottomBar));

      final labels = [
        for (final type in EditorEffectType.values)
          videoEffectLabel(context, type),
      ];

      expect(labels.toSet(), hasLength(labels.length));
      expect(
        labels,
        containsAll([
          l10n.videoEditorEffectTimeSplit,
          l10n.videoEditorEffectLongExposure,
          l10n.videoEditorEffectMotionOnly,
          l10n.videoEditorEffectStutter,
          l10n.videoEditorEffectTimeWarp,
          l10n.videoEditorEffectCloneTrail,
          l10n.videoEditorEffectTapeRewind,
          l10n.videoEditorEffectDatamosh,
          l10n.videoEditorEffectPixelSort,
          l10n.videoEditorEffectDeepFried,
          l10n.videoEditorEffectPixelStretch,
          l10n.videoEditorEffectEightBit,
          l10n.videoEditorEffectAnaglyph,
          l10n.videoEditorEffectCamcorder,
          l10n.videoEditorEffectHandheld,
          l10n.videoEditorEffectFilmBurn,
          l10n.videoEditorEffectLedWall,
          l10n.videoEditorEffectCctv,
          l10n.videoEditorEffectRiso,
          l10n.videoEditorEffectWatercolor,
          l10n.videoEditorEffectOilPaint,
          l10n.videoEditorEffectPencilSketch,
          l10n.videoEditorEffectNeonEdges,
          l10n.videoEditorEffectAscii,
          l10n.videoEditorEffectStainedGlass,
          l10n.videoEditorEffectThermal,
          l10n.videoEditorEffectNightVision,
          l10n.videoEditorEffectXRay,
          l10n.videoEditorEffectHologram,
          l10n.videoEditorEffectEmboss,
          l10n.videoEditorEffectBlueprint,
          l10n.videoEditorEffectPopArt,
          l10n.videoEditorEffectPaperCut,
          l10n.videoEditorEffectCrossStitch,
          l10n.videoEditorEffectBricks,
          l10n.videoEditorEffectPinch,
          l10n.videoEditorEffectFrostedGlass,
          l10n.videoEditorEffectHeatHaze,
          l10n.videoEditorEffectShatteredGlass,
          l10n.videoEditorEffectTinyPlanet,
          l10n.videoEditorEffectHandheldSway,
          l10n.videoEditorEffectSpeedLines,
          l10n.videoEditorEffectLightRays,
          l10n.videoEditorEffectAnamorphic,
          l10n.videoEditorEffectPrism,
          l10n.videoEditorEffectWindowLight,
          l10n.videoEditorEffectSpotlight,
          l10n.videoEditorEffectDisco,
          l10n.videoEditorEffectLaser,
          l10n.videoEditorEffectLightning,
          l10n.videoEditorEffectLensFlare,
          l10n.videoEditorEffectPoliceLights,
          l10n.videoEditorEffectAurora,
          l10n.videoEditorEffectFirelight,
          l10n.videoEditorEffectBlackLight,
          l10n.videoEditorEffectShockwave,
          l10n.videoEditorEffectSubwoofer,
          l10n.videoEditorEffectHeartbeat,
          l10n.videoEditorEffectSlowZoom,
          l10n.videoEditorEffectPlasma,
          l10n.videoEditorEffectEnergyWave,
          l10n.videoEditorEffectSmokeBurst,
          l10n.videoEditorEffectTealOrange,
          l10n.videoEditorEffectBleachBypass,
          l10n.videoEditorEffectInstantPhoto,
          l10n.videoEditorEffectWebcam,
          l10n.videoEditorEffectBrokenScreen,
          l10n.videoEditorEffectDigitalRain,
          l10n.videoEditorEffectChalkboard,
          l10n.videoEditorEffectUnderwater,
          l10n.videoEditorEffectBlackHole,
          l10n.videoEditorEffectInsectEye,
          l10n.videoEditorEffectStarGlint,
          l10n.videoEditorEffectTilt3d,
          l10n.videoEditorEffectFrozenWindow,
          l10n.videoEditorEffectPixelDust,
          l10n.videoEditorEffectRobotVision,
          l10n.videoEditorEffectKnitted,
          l10n.videoEditorEffectLineRelief,
          l10n.videoEditorEffectFunhouseMirror,
          l10n.videoEditorEffectMirrorLake,
          l10n.videoEditorEffectFrost,
          l10n.videoEditorEffectNeonFrame,
          l10n.videoEditorEffectPassingCar,
          l10n.videoEditorEffectTimeMirror,
          l10n.videoEditorEffectLenticular,
          l10n.videoEditorEffectPhotoRain,
          l10n.videoEditorEffectScratchArt,
          l10n.videoEditorEffectVinyl,
          l10n.videoEditorEffectSandstorm,
          l10n.videoEditorEffectStreamers,
          l10n.videoEditorEffectDandelions,
          l10n.videoEditorEffectBats,
          l10n.videoEditorEffectStarFlight,
          l10n.videoEditorEffectColorPowder,
          l10n.videoEditorEffectSilver,
          l10n.videoEditorEffectInfrared,
          l10n.videoEditorEffectHorror,
          l10n.videoEditorEffectColorSplash,
          l10n.videoEditorEffectCyberpunk,
          l10n.videoEditorEffectVaporwave,
          l10n.videoEditorEffectRainbowCycle,
          l10n.videoEditorEffectFadeIn,
          l10n.videoEditorEffectFadeOut,
          l10n.videoEditorEffectCircleOpen,
          l10n.videoEditorEffectCircleClose,
          l10n.videoEditorEffectCinemaOpen,
          l10n.videoEditorEffectCinemaClose,
          l10n.videoEditorEffectCurtainOpen,
          l10n.videoEditorEffectCurtainClose,
          l10n.videoEditorEffectFocusIn,
          l10n.videoEditorEffectFocusOut,
          l10n.videoEditorEffectShutterOpen,
          l10n.videoEditorEffectShutterClose,
          l10n.videoEditorEffectBlindsOpen,
          l10n.videoEditorEffectBlindsClose,
          l10n.videoEditorEffectEyesOpen,
          l10n.videoEditorEffectEyesClose,
          l10n.videoEditorEffectInkIn,
          l10n.videoEditorEffectInkOut,
          l10n.videoEditorEffectZipperOpen,
          l10n.videoEditorEffectZipperClose,
          l10n.videoEditorEffectBurnIn,
          l10n.videoEditorEffectBurnOut,
          l10n.videoEditorEffectFoggyGlass,
          l10n.videoEditorEffectFoggedUp,
          l10n.videoEditorEffectSnowWiper,
          l10n.videoEditorEffectSnowedIn,
        ]),
      );
    });

    test('draws the tile of every effect Divine renders but the echo and the '
        'stutter with its shader', () {
      for (final type in EditorEffectType.values) {
        final tile = shaderTileOf(type);
        if (type.builtIn != null ||
            type == EditorEffectType.echo ||
            type == EditorEffectType.stutter) {
          expect(tile, isNull, reason: type.name);
        } else {
          expect(tile?.asset, startsWith('shaders/'), reason: type.name);
          expect(tile?.values, isNotEmpty, reason: type.name);
        }
      }
      // One shader draws every particle style, told apart by its third value.
      expect(
        [
          EditorEffectType.snow,
          EditorEffectType.confetti,
          EditorEffectType.hearts,
          EditorEffectType.sparkles,
          EditorEffectType.rain,
          EditorEffectType.leaves,
          EditorEffectType.blossoms,
          EditorEffectType.bubbles,
          EditorEffectType.bokeh,
          EditorEffectType.notes,
          EditorEffectType.stars,
          EditorEffectType.fireflies,
          EditorEffectType.embers,
          EditorEffectType.money,
          EditorEffectType.balloons,
          EditorEffectType.fireworks,
          EditorEffectType.fog,
          EditorEffectType.butterflies,
          EditorEffectType.flames,
          EditorEffectType.shootingStars,
          EditorEffectType.paperPlanes,
          EditorEffectType.streamers,
          EditorEffectType.dandelions,
          EditorEffectType.bats,
          EditorEffectType.starFlight,
          EditorEffectType.colorPowder,
        ].map((type) => shaderTileOf(type)!.values[2]),
        [for (var style = 0; style < 26; style++) style],
      );
      // The shooting stars' tile is half a second later than the others, when
      // two meteors are on their way across.
      expect(shaderTileOf(EditorEffectType.shootingStars)!.values[1], 3.5);
      expect(shaderTileOf(EditorEffectType.flames)!.values[1], 3.0);
      expect(shaderTileOf(EditorEffectType.paperPlanes)!.values[1], 3.0);
      // After the size, speed, wind and fade come the fireworks' twelve
      // bursts, each an age and a seed: none for the other particles, and two
      // bursts and a rising rocket for the fireworks.
      const none = [-1000.0, 0.0];
      expect(shaderTileOf(EditorEffectType.snow)!.values.skip(7), [
        for (var slot = 0; slot < 12; slot++) ...none,
      ]);
      expect(shaderTileOf(EditorEffectType.fireworks)!.values.skip(7), [
        0.35, 2.0, 0.9, 1.0, -0.3, 3.0, //
        for (var slot = 3; slot < 12; slot++) ...none,
      ]);
      // The emoji rain has its own shader, as it reads the emoji's picture:
      // full strength, three seconds in, the default size, speed and wind,
      // falling, and no fade.
      final emojiRain = shaderTileOf(EditorEffectType.emojiRain)!;
      expect(emojiRain.asset, 'shaders/emoji_rain.frag');
      expect(emojiRain.values, [1.0, 3.0, 1.0, 1.0, 0.0, 1.0, 1.0]);
      // One shader paints watercolour and oil, told apart by its second value.
      expect(
        [
          EditorEffectType.watercolor,
          EditorEffectType.oilPaint,
        ].map(shaderTileOf),
        everyElement(
          isA<ShaderTile>().having(
            (tile) => tile.asset,
            'asset',
            'shaders/paint.frag',
          ),
        ),
      );
      expect(shaderTileOf(EditorEffectType.watercolor)!.values[1], 0);
      expect(shaderTileOf(EditorEffectType.oilPaint)!.values[1], 1);
      // One shader draws every look, from the look's own table; the colour
      // splash, the stylized looks and the rainbow cycle listed with them
      // have their own.
      for (final type in EditorEffectCategory.looks.types.where(
        (type) => lookTableAssets.containsKey(type.customId),
      )) {
        expect(
          shaderTileOf(type)?.asset,
          'shaders/look.frag',
          reason: type.name,
        );
        expect(
          shaderTileTextureOf(type),
          lookTableAssets[type.customId],
          reason: type.name,
        );
      }
      // The ASCII, camcorder and security cam tiles read the glyphs their
      // native effects draw from, and the emoji mosaic an atlas of emoji the
      // tile draws itself; no other effect reads a second texture.
      expect(shaderTileTextureOf(EditorEffectType.emojiMosaic), isNotNull);
      expect(shaderTileTextureOf(EditorEffectType.ascii), asciiGlyphsAsset);
      expect(
        shaderTileTextureOf(EditorEffectType.camcorder),
        dateStampGlyphsAsset,
      );
      expect(shaderTileTextureOf(EditorEffectType.cctv), dateStampGlyphsAsset);
      for (final type in EditorEffectType.values) {
        if (type == EditorEffectType.ascii ||
            type == EditorEffectType.camcorder ||
            type == EditorEffectType.cctv ||
            type == EditorEffectType.emojiMosaic ||
            lookTableAssets.containsKey(type.customId)) {
          continue;
        }
        expect(shaderTileTextureOf(type), isNull, reason: type.name);
      }
      // The camcorder tile at full strength, with its first grain pattern,
      // its default grain, its REC lit, the stamp's length, its colour and
      // the stamp a new one starts with, -1 after its last glyph.
      expect(
        shaderTileOf(
          EditorEffectType.camcorder,
          dateStamp: const DateStampDefaults(
            day: 19981224,
            layout: DateStampLayout.monthDayYearSlashes,
          ),
        )!.values,
        [
          1.0, 0.0, 1.0, 1.0, 1.0, 10.0, //
          242 / 255, 242 / 255, 242 / 255, //
          1.0, 2.0, 11.0, 2.0, 4.0, 11.0, 1.0, 9.0, 9.0, 8.0, -1.0, -1.0, //
        ],
      );
      // Before the editor knows the recording day, the tile has no stamp.
      expect(
        shaderTileOf(EditorEffectType.camcorder)!.values.skip(5),
        [0.0, 242 / 255, 242 / 255, 242 / 255, ...List.filled(12, -1.0)],
      );
      // The handheld screen at full strength, with its default pixels, gaps
      // and pea green shades.
      expect(shaderTileOf(EditorEffectType.handheld)!.values, [
        1.0, 1.0, 1.0, //
        155 / 255, 188 / 255, 15 / 255, //
        15 / 255, 56 / 255, 15 / 255, //
      ]);
      // The film burn halfway through its window, its first spots open and
      // its default arrangement; the LED wall at its default light size.
      expect(shaderTileOf(EditorEffectType.filmBurn)!.values, [
        1.0,
        filmBurnTileProgress,
        0.0,
        0.0,
      ]);
      expect(shaderTileOf(EditorEffectType.ledWall)!.values, [1.0, 1.0]);
      // The security cam tile at full strength, with its first noise
      // pattern, its default noise and tint, the timestamp's length, and the
      // day, a space and the clock at the time the video was recorded, -1
      // after its last glyph.
      expect(
        shaderTileOf(
          EditorEffectType.cctv,
          dateStamp: const DateStampDefaults(
            day: 19981224,
            layout: DateStampLayout.monthDayYearSlashes,
            secondOfDay: 51785,
          ),
        )!.values,
        [
          1.0, 0.0, 1.0, 0.35, 19.0, //
          1.0, 2.0, 11.0, 2.0, 4.0, 11.0, 1.0, 9.0, 9.0, 8.0, -1.0, //
          1.0, 4.0, 18.0, 2.0, 3.0, 18.0, 0.0, 5.0, -1.0, //
        ],
      );
      // Before the editor knows when the video was recorded, the clock
      // stands alone at midnight.
      expect(cctvTileValues(null).skip(4), [
        8.0,
        0.0, 0.0, 18.0, 0.0, 0.0, 18.0, 0.0, 0.0, //
        ...List.filled(12, -1.0),
      ]);
      // The colour splash at full strength, keeping its default red, 2.2°
      // below 0° on the colour wheel, within 15° and fading over 10° more.
      final splash = shaderTileOf(EditorEffectType.colorSplash)!;
      expect(splash.asset, 'shaders/color_splash.frag');
      expect(splash.values, [
        1.0,
        ...colorSplashKeyOf(0xFFE0242C),
        15.0,
        10.0,
      ]);
      // One shader draws cyberpunk and vaporwave, told apart by its second
      // value, at full strength.
      final cyberpunk = shaderTileOf(EditorEffectType.cyberpunk)!;
      expect(cyberpunk.asset, 'shaders/stylized_look.frag');
      expect(cyberpunk.values, [1.0, 0.0]);
      final vaporwave = shaderTileOf(EditorEffectType.vaporwave)!;
      expect(vaporwave.asset, 'shaders/stylized_look.frag');
      expect(vaporwave.values, [1.0, 1.0]);
      // The rainbow cycle's still stands a third of the way round, at full
      // strength.
      final rainbow = shaderTileOf(EditorEffectType.rainbowCycle)!;
      expect(rainbow.asset, 'shaders/rainbow_cycle.frag');
      expect(rainbow.values, [1.0, closeTo(2 * pi / 3, 1e-12)]);
      // One shader draws both tunnels, the spiral one told apart by its last
      // value.
      final tunnels = [EditorEffectType.tunnel, EditorEffectType.spiralTunnel];
      expect(tunnels.map((type) => shaderTileOf(type)!.asset), [
        'shaders/tunnel.frag',
        'shaders/tunnel.frag',
      ]);
      expect(tunnels.map((type) => shaderTileOf(type)!.values.last), [
        0.0,
        1.0,
      ]);
      // One shader draws the fisheye and the pinch: the bulge turned round
      // for the pinch, which reaches a quarter of the diagonal by default.
      expect(shaderTileOf(EditorEffectType.fisheye)!.values, [
        0.8,
        0.5,
        0.5,
        1.0,
      ]);
      expect(
        shaderTileOf(EditorEffectType.pinch),
        isA<ShaderTile>()
            .having((tile) => tile.asset, 'asset', 'shaders/fisheye.frag')
            .having((tile) => tile.values, 'values', [-0.8, 0.5, 0.5, 0.5]),
      );
      // Frosted glass at full strength, frosted as much as by default.
      expect(
        shaderTileOf(EditorEffectType.frostedGlass),
        isA<ShaderTile>()
            .having((tile) => tile.asset, 'asset', 'shaders/frosted_glass.frag')
            .having((tile) => tile.values, 'values', [1.0, 1.0]),
      );
      // A whole tiny planet at full strength, its default size, upright.
      expect(
        shaderTileOf(EditorEffectType.tinyPlanet),
        isA<ShaderTile>()
            .having((tile) => tile.asset, 'asset', 'shaders/tiny_planet.frag')
            .having((tile) => tile.values, 'values', [1.0, 1.0, 1.0, 0.0]),
      );
      // The heat haze before its waves rise, at their default size.
      expect(shaderTileOf(EditorEffectType.heatHaze)!.values, [
        1.0,
        0.0,
        0.0,
        1.0,
      ]);
      // Shattered glass at full strength, hit in the middle, broken by 14
      // cracks out at the default size, at its first break.
      expect(shaderTileOf(EditorEffectType.shatteredGlass)!.values, [
        1.0,
        0.5,
        0.5,
        14.0,
        0.0,
      ]);
      // The speed lines at full strength, white, from the middle, at the
      // default count, width and reach, 0.185 s into the first beat's burst.
      expect(shaderTileOf(EditorEffectType.speedLines)!.values, [
        1.0,
        0.5,
        0.5,
        48.0,
        1.0,
        1.0,
        1.0,
        1.0,
        0.55,
        0.0,
        1.0,
        0.185,
        0.0,
      ]);
      // The hologram at full strength, in its default cyan-blue, scanlines
      // and fringe, its band two fifths of the way up at its default
      // strength, and no flicker.
      final hologram = shaderTileOf(EditorEffectType.hologram)!;
      expect(hologram.asset, 'shaders/hologram.frag');
      expect(hologram.values, [
        1.0, 64 / 255, 208 / 255, 1.0, 1.0, 1.0, //
        0.0, 0.4, 1.0, //
        1.0, 0.0, 0.0, 0.0, //
      ]);
      // The emboss at full strength and its default depth.
      final emboss = shaderTileOf(EditorEffectType.emboss)!;
      expect(emboss.asset, 'shaders/emboss.frag');
      expect(emboss.values, [1.0, 1.0]);
      // The blueprint at full strength, its default sensitivity and grid.
      final blueprint = shaderTileOf(EditorEffectType.blueprint)!;
      expect(blueprint.asset, 'shaders/blueprint.frag');
      expect(blueprint.values, [1.0, 0.5, 1.0]);
      // The handheld sway stands where its tile does with reduced motion.
      final still = handheldSwayTileOf(handheldSwayTileStill);
      expect(shaderTileOf(EditorEffectType.handheldSway)!.asset, still.asset);
      expect(shaderTileOf(EditorEffectType.handheldSway)!.values, still.values);
      // So does the slow zoom.
      final zoomed = slowZoomTileOf(slowZoomTileStill);
      expect(shaderTileOf(EditorEffectType.slowZoom)!.asset, zoomed.asset);
      expect(shaderTileOf(EditorEffectType.slowZoom)!.values, zoomed.values);
      // One shader draws both bass hits, the subwoofer told apart by its third
      // value: the shockwave with its ring on the way out, the subwoofer
      // bulged out right as it hits.
      final bassHits = [EditorEffectType.shockwave, EditorEffectType.subwoofer];
      expect(bassHits.map((type) => shaderTileOf(type)!.asset), [
        'shaders/bass_hit.frag',
        'shaders/bass_hit.frag',
      ]);
      // Full strength, the moment, the style, then the default look:
      // reach, where it hits, shake, punch and the shockwave's fringes.
      expect(shaderTileOf(EditorEffectType.shockwave)!.values, [
        1.0,
        0.12,
        0.0,
        1.0,
        0.5,
        0.5,
        1.0,
        1.0,
        1.0,
      ]);
      expect(shaderTileOf(EditorEffectType.subwoofer)!.values.take(3), [
        1.0,
        0.0,
        1.0,
      ]);
      // The heartbeat at full strength on its lub, at the default punch: the
      // picture pumped almost all the way in and the vignette swollen.
      expect(
        shaderTileOf(EditorEffectType.heartbeat)!.asset,
        'shaders/heartbeat.frag',
      );
      expect(shaderTileOf(EditorEffectType.heartbeat)!.values, [
        1.0,
        HeartbeatPulse.pumpAt(HeartbeatPulse.tileSeconds),
        HeartbeatPulse.swellAt(HeartbeatPulse.tileSeconds),
      ]);
      expect(
        heartbeatTileValues(EditorEffectType.heartbeat)[1],
        closeTo(0.99, 0.01),
      );
      // One shader draws every blast, told apart by its third value.
      final blasts = [
        EditorEffectType.plasma,
        EditorEffectType.energyWave,
        EditorEffectType.smokeBurst,
      ];
      expect(
        blasts.map((type) => shaderTileOf(type)!.asset),
        everyElement('shaders/blast.frag'),
      );
      // The style third, and each blast's own colour last.
      expect(blasts.map((type) => shaderTileOf(type)!.values[2]), [
        0.0,
        1.0,
        2.0,
      ]);
      expect(shaderTileOf(EditorEffectType.energyWave)!.values.skip(8), [
        1.0,
        41 / 255,
        15 / 255,
      ]);
      // One shader draws every intro and outro: halfway covered and halfway
      // through, at its look's starting structure, the look told apart by
      // its third value, which an intro shares with the outro of the same
      // look, and which of the two it is by the sign of the fourth; 0.6 seconds
      // in, of the 1.2 a tile plays for; and a circle.
      for (final type in EditorEffectType.values.where((t) => t.isIntroOutro)) {
        final look = type.introOutroLook!;
        final tile = shaderTileOf(type)!;
        expect(tile.asset, 'shaders/intro_outro.frag', reason: type.name);
        expect(tile.values, [
          0.5,
          look.startingIntensity,
          look.index.toDouble(),
          if (type.placement == EditorEffectPlacement.ending) 0.01 else -0.01,
          0.5,
          0.6,
          IrisShape.circle.index.toDouble(),
        ], reason: type.name);
      }
      expect(
        introOutroTileValues(
          EditorEffectType.outroCurtain,
          amount: 0.8,
          progress: 0.25,
          swing: 0.3,
        ),
        [0.8, IntroOutroLook.curtain.startingIntensity, 3.0, 0.3, 0.25, 0.3, 0],
      );
      expect(
        introOutroTileValues(
          EditorEffectType.introCountdown,
          amount: 0.2,
          progress: 0.9,
        ),
        [
          0.2,
          IntroOutroLook.countdown.startingIntensity,
          6.0,
          0.0,
          0.9,
          1.08,
          0,
        ],
      );
      // The lightning tile fills the shader's four vec4 uniforms: how bright
      // the flash and the bolt are, then the shape of the first bolt; then
      // the flash's colour and the glow's.
      final lightning = shaderTileOf(EditorEffectType.lightning)!;
      expect(lightning.values, hasLength(2 + lightningBoltValueCount + 6));
      expect(
        lightning.values.skip(2).take(lightningBoltValueCount),
        lightningBolt(0),
      );
      expect(lightning.values.skip(2 + lightningBoltValueCount + 3), [
        0.55,
        0.65,
        1.0,
      ]);
      // The lens flare tile flares at full sensitivity, above the default,
      // so a dim thumbnail shows it too.
      final lensFlare = shaderTileOf(EditorEffectType.lensFlare)!;
      expect(lensFlare.values, hasLength(6));
      expect(lensFlare.values.last, 1.0);
      expect(
        effectSettingDefaultOf<double>(
          EditorEffectType.lensFlare,
          EffectSettingKeys.sensitivity,
          fallback: 0,
        ),
        lessThan(lensFlare.values.last),
      );
      // The police lights tile shows the left light lit and the right one
      // going dark, red on the left and blue on the right.
      final police = shaderTileOf(EditorEffectType.policeLights)!.values;
      expect(police, hasLength(10));
      expect(police[1], greaterThan(police[2]));
      expect(police[3], greaterThan(police[5]));
      expect(police[8], greaterThan(police[6]));
    });

    group('$EffectStylePreview', () {
      testWidgets('shows the built-in effects at their own strength', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: EffectStylePreview(
              path: '/no/such/thumbnail.jpg',
              style: EffectStyle(
                effects: [
                  EditorVideoEffect.of(
                    id: 'vignette',
                    type: const EditorEffectType.builtIn(.vignette),
                    intensity: 0.6,
                  ),
                  EditorVideoEffect.of(
                    id: 'horror',
                    type: EditorEffectType.horror,
                    intensity: 0.8,
                  ),
                ],
              ),
            ),
          ),
        );

        final preview = tester.widget<VideoEffectPreview>(
          find.byType(VideoEffectPreview),
        );
        expect(preview.effects, hasLength(1));
        expect(preview.effects.single.type, equals(VideoEffectType.vignette));
        expect(preview.effects.single.intensity, equals(0.6));
      });

      test('has a tile for every effect of the ready-made styles that shows '
          'on a still', () {
        for (final style in ReadyMadeEffectStyle.values) {
          for (final effect in style.style.effects) {
            if (effect.custom == null || effect.type.isIntroOutro) continue;
            expect(
              shaderTileOf(effect.type),
              isNotNull,
              reason: '${style.name}: ${effect.type.name}',
            );
          }
        }
      });
    });

    group('colorSplashKeyOf', () {
      double hueOf(int argb) {
        final [x, y, _] = colorSplashKeyOf(argb);
        return atan2(y, x) * 180 / pi;
      }

      test('places the primary and secondary colours every 60° from '
          'red', () {
        expect(hueOf(0xFFFF0000), closeTo(0, 1e-6));
        expect(hueOf(0xFFFFFF00), closeTo(60, 1e-4));
        expect(hueOf(0xFF00FF00), closeTo(120, 1e-4));
        expect(hueOf(0xFF00FFFF), closeTo(180, 1e-4));
        expect(hueOf(0xFF0000FF), closeTo(-120, 1e-4));
        expect(hueOf(0xFFFF00FF), closeTo(-60, 1e-4));
        expect(hueOf(0xFFE0242C), closeTo(-2.2, 0.1));
      });

      test('gives a grey, or a grey with a faint tint, no hue', () {
        for (final grey in [0xFF000000, 0xFF808080, 0xFFFFFFFF]) {
          expect(colorSplashKeyOf(grey), [1, 0, 0], reason: '$grey');
        }
        expect(colorSplashKeyOf(0xFF848080)[2], 0);
      });

      test('gives a dark or a pale colour its full hue', () {
        expect(colorSplashKeyOf(0xFF400000), [
          closeTo(1, 1e-9),
          closeTo(0, 1e-9),
          1.0,
        ]);
        expect(colorSplashKeyOf(0xFFFFC0CB)[2], 1);
      });
    });

    // The native PixelSortVideoEffect sorts from a luma of 0.8 - 0.6 times
    // the sensitivity, and its direction 0 runs down along (0, -1, 1).
    test('sorts the pixel sort tile as the renderers sort a new one, and '
        'slides the datamosh tile', () {
      const type = EditorEffectType.pixelSort;
      final sensitivity = effectSettingDefaultOf<double>(
        type,
        EffectSettingKeys.sensitivity,
        fallback: -1,
      );
      final length = effectSettingDefaultOf<double>(
        type,
        EffectSettingKeys.length,
        fallback: -1,
      );

      expect(
        shaderTileOf(type),
        isA<ShaderTile>()
            .having((tile) => tile.asset, 'asset', 'shaders/pixel_sort.frag')
            .having((tile) => tile.values, 'values', [
              1.0,
              closeTo(0.8 - 0.6 * sensitivity, 1e-9),
              length,
              0.0,
              -1.0,
              1.0,
            ]),
      );
      expect(
        effectSettingDefaultOf<int>(
          type,
          EffectSettingKeys.direction,
          fallback: -1,
        ),
        0,
      );
      expect(
        shaderTileOf(EditorEffectType.datamosh),
        isA<ShaderTile>()
            .having((tile) => tile.asset, 'asset', 'shaders/datamosh.frag')
            .having((tile) => tile.values.single, 'shift', greaterThan(0)),
      );
    });

    // The native DeepFriedVideoEffect reads its cast as red, green and blue,
    // then the block size and the grain, after the intensity.
    test('fries the deep fried tile in its red-orange cast, at the default '
        'block size and grain', () {
      final tile = shaderTileOf(EditorEffectType.deepFried)!;

      expect(tile.asset, 'shaders/deep_fried.frag');
      expect(tile.values, [1.0, 1.0, 89 / 255, 20 / 255, 1.0, 1.0]);
    });

    // The native PixelStretchVideoEffect reads the time and the window after
    // the intensity, then the reach, the speed and the streaks' axis.
    test('holds the cut line of the pixel stretch tile halfway down, its '
        'streaks running down from it', () {
      final tile = shaderTileOf(EditorEffectType.pixelStretch)!;

      expect(tile.asset, 'shaders/pixel_stretch.frag');
      expect(tile.values, [1.0, 0.0, 0.0, 0.5, 1.0, 0.0, -1.0, 1.0]);
    });

    // The clone trail tile's subject stands at 72% of the width, and its
    // oldest clone six times the default five frames behind it.
    test('walks six clones of the clone trail tile across the thumbnail, '
        'all of them inside it, at the default spacing', () {
      const type = EditorEffectType.cloneTrail;
      final tile = shaderTileOf(type)!;
      final [copies, shift, spacing] = tile.values;

      expect(tile.asset, 'shaders/clone_trail.frag');
      expect(copies, 6);
      expect(
        spacing,
        effectSettingDefaultOf<double>(
          type,
          EffectSettingKeys.spacing,
          fallback: -1,
        ),
      );
      expect(shift, greaterThan(0));
      expect(0.72 - copies * 5 * spacing * shift, greaterThan(0));
    });

    // The native TapeRewindSweep gives frame 1 of a window noise pattern 1
    // and half the burst of the jump back.
    test('draws the tape rewind tile a frame after it starts, with that '
        "frame's noise and burst", () {
      expect(
        shaderTileOf(EditorEffectType.tapeRewind),
        isA<ShaderTile>()
            .having((tile) => tile.asset, 'asset', 'shaders/tape_rewind.frag')
            .having((tile) => tile.values, 'values', [
              closeTo(1 / 30, 1e-9),
              1.0,
              0.5,
            ]),
      );
    });

    group('handheldSwayTileOf', () {
      final sway = HandheldSway(
        loopSeconds: HandheldSwayTile.loop.inMicroseconds / 1e6,
      );

      test("sways twice as far as the effect, through the effect's "
          'shader', () {
        final tile = handheldSwayTileOf(0.3);
        final at = sway.at(0.3 * sway.loopSeconds);

        expect(tile.asset, 'shaders/handheld_sway.frag');
        expect(tile.values, [
          for (final value in [
            at.x,
            at.y,
            at.roll,
            sway.bound.x,
            sway.bound.y,
            sway.bound.roll,
          ])
            closeTo(2 * value, 1e-12),
        ]);
      });

      test('ends its loop where it began, and moves in between', () {
        final start = handheldSwayTileOf(0).values;
        final end = handheldSwayTileOf(1).values;
        for (var i = 0; i < start.length; i++) {
          expect(end[i], closeTo(start[i], 1e-12), reason: 'value $i');
        }
        expect(handheldSwayTileOf(0.5).values, isNot(start));
      });

      test('stands still rolled about as far as it goes', () {
        final still = handheldSwayTileOf(handheldSwayTileStill).values;

        expect(still[2].abs(), greaterThan(0.9 * still[5]));
      });
    });

    group('slowZoomTileOf', () {
      test('zooms in as the effect does at full strength and its default '
          "settings, through the effect's shader", () {
        final tile = slowZoomTileOf(0.3);
        final at = const SlowZoom().at(0.3);

        expect(tile.asset, 'shaders/slow_zoom.frag');
        expect(tile.values, [at.zoom, at.x, at.y]);
        expect(
          effectSettingValuesOf(EditorEffectType.slowZoom, const {}),
          {
            EffectSettingKeys.direction: 1,
            EffectSettingKeys.centerX: const SlowZoom().centerX,
            EffectSettingKeys.centerY: const SlowZoom().centerY,
          },
        );
      });

      test('starts on the whole thumbnail and stands still zoomed in as far '
          'as it goes', () {
        expect(slowZoomTileOf(0).values, [1.0, 0.5, 0.5]);
        expect(
          slowZoomTileOf(slowZoomTileStill).values.first,
          closeTo(1 + SlowZoom.reach, 1e-12),
        );
      });
    });

    for (final reduceMotion in [false, true]) {
      testWidgets(
        'zooms the slow zoom tile unless motion is reduced '
        '(reduceMotion: $reduceMotion)',
        (tester) async {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: const SlowZoomTile(path: 'missing.jpg'),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));

          expect(tester.hasRunningAnimations, !reduceMotion);
        },
      );
    }

    group('rainbowCycleTileOf', () {
      test('turns the hues once round the wheel over the loop, through the '
          "effect's shader at full strength", () {
        expect(rainbowCycleTileOf(0).values, [1.0, 0.0]);
        expect(rainbowCycleTileOf(0.25).values, [1.0, closeTo(pi / 2, 1e-12)]);
        expect(rainbowCycleTileOf(1).values, [1.0, closeTo(2 * pi, 1e-12)]);
        expect(rainbowCycleTileOf(0.5).asset, 'shaders/rainbow_cycle.frag');
      });
    });

    for (final reduceMotion in [false, true]) {
      testWidgets(
        'turns the rainbow cycle tile unless motion is reduced '
        '(reduceMotion: $reduceMotion)',
        (tester) async {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: const RainbowCycleTile(path: 'missing.jpg'),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));

          expect(tester.hasRunningAnimations, !reduceMotion);
        },
      );
    }

    for (final reduceMotion in [false, true]) {
      testWidgets(
        'sways the handheld sway tile unless motion is reduced '
        '(reduceMotion: $reduceMotion)',
        (tester) async {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: const HandheldSwayTile(path: 'missing.jpg'),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));

          expect(tester.hasRunningAnimations, !reduceMotion);
        },
      );
    }

    test('holds a tile where its effect starts, plays it, and holds it '
        'where it ends', () {
      expect(introOutroTileProgress(0), 0);
      expect(introOutroTileProgress(0.1), 0);
      expect(introOutroTileProgress(0.375), closeTo(0.5, 1e-9));
      expect(introOutroTileProgress(0.7), 1);
      expect(introOutroTileProgress(0.99), 1);
    });

    for (final reduceMotion in [false, true]) {
      testWidgets(
        'plays an intro or outro tile over and over unless motion is '
        'reduced (reduceMotion: $reduceMotion)',
        (tester) async {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: const IntroOutroTile(
                path: 'missing.jpg',
                type: EditorEffectType.outroFade,
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));

          expect(tester.hasRunningAnimations, !reduceMotion);
        },
      );
    }

    test('pans the stutter tile in held steps, from side to side', () {
      final shifts = [
        for (var step = 0; step < 36; step++) stutterTileShift(step / 36),
      ];
      // Two moments of the same step show the same shift: the pan holds.
      for (var step = 0; step < 36; step += 2) {
        expect(shifts[step + 1], shifts[step], reason: 'step $step');
      }
      expect(shifts.toSet().length, greaterThan(8));
      expect(shifts.reduce(max), closeTo(0.08, 0.01));
      expect(shifts.reduce(min), closeTo(-0.08, 0.01));
    });

    for (final reduceMotion in [false, true]) {
      testWidgets(
        'pans the stutter tile unless motion is reduced '
        '(reduceMotion: $reduceMotion)',
        (tester) async {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(disableAnimations: reduceMotion),
              child: const StutterTile(path: 'missing.jpg'),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));

          expect(tester.hasRunningAnimations, !reduceMotion);
        },
      );
    }

    testWidgets('marks the picked effect and the shown category as selected '
        'for screen readers, and titles each section', (tester) async {
      usePhoneSize(tester);
      // Not in the first section, which the tabs show anyway.
      cubit.selectType(
        const EditorEffectType.builtIn(VideoEffectType.vignette),
      );
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(
        tester.getSemantics(
          find.bySemanticsLabel(l10n.videoEditorEffectVignette),
        ),
        matchesSemantics(
          label: l10n.videoEditorEffectVignette,
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasTapAction: true,
          hasLongPressAction: true,
          onLongPressHint: l10n.videoEditorEffectAddToFavorites(
            l10n.videoEditorEffectVignette,
          ),
        ),
      );
      expect(
        tester.getSemantics(tab(EditorEffectCategory.light)),
        isSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(tab(EditorEffectCategory.retro)),
        isSemantics(isSelected: false),
      );
      expect(
        tester
            .getSemantics(header(EditorEffectCategory.light))
            .flagsCollection
            .isHeader,
        isTrue,
      );
    });

    testWidgets('stops growing with the text past 125%', (tester) async {
      final bar = find.byType(VideoEditorEffectsBottomBar);
      final heights = <double>[];
      for (final textScale in [1.0, 1.25, 3.0]) {
        await tester.pumpWidget(buildWidget(textScale: textScale));
        heights.add(tester.getSize(bar).height);
      }

      expect(heights[1], greaterThan(heights[0]));
      expect(heights[2], heights[1]);
    });

    // 19 / 17 is iOS's text size one step above the default. It makes a tile
    // name 17.88 px tall, which the text engine rounds up to a whole pixel.
    for (final textScale in [1.0, 19 / 17, 3.0]) {
      testWidgets('is as tall as the editor reserves for it, and fits, at text '
          'scale ${textScale.toStringAsFixed(2)}', (tester) async {
        await tester.pumpWidget(buildWidget(textScale: textScale));

        expect(tester.takeException(), isNull);
        final bar = find.byType(VideoEditorEffectsBottomBar);
        expect(
          tester.getSize(bar).height,
          moreOrLessEquals(
            VideoEditorEffectsBottomBar.heightOf(tester.element(bar)),
          ),
        );
      });
    }
  });
}
