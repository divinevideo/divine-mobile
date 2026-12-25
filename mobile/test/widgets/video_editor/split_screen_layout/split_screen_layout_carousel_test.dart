// ABOUTME: Tests for the carousel of split-screen layouts: a swipe picks the
// ABOUTME: next one, unless it moves the footage of the marked cell

import 'dart:ui' show GestureSettings;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_layout_carousel.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_layout_preview.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

DivineVideoClip _clip(String id) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/documents/$id.mp4'),
  duration: const Duration(seconds: 2),
  recordedAt: DateTime(2026),
  targetAspectRatio: .vertical,
  originalAspectRatio: 9 / 16,
);

void main() {
  group(SplitScreenLayoutCarousel, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late SplitScreenLayoutCubit cubit;
    late List<int> tappedCells;
    late bool isMoving;

    Future<void> pump(
      WidgetTester tester, {
      bool marksCell = false,
      bool reduceMotion = false,
    }) async {
      tester.view.physicalSize = const Size(390, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tappedCells = [];
      isMoving = false;
      cubit = SplitScreenLayoutCubit(
        aspectRatio: model.AspectRatio.vertical,
        borderColor: VineTheme.backgroundColor,
      )..clipsPicked([_clip('a'), _clip('b')]);
      cubit.cellSelected(0);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: SplitScreenLayoutCarousel(
                marksCell: marksCell,
                onCellTap: tappedCells.add,
                onReplaceClip: () {},
                onMovingChanged: (moving) => isMoving = moving,
              ),
            ),
          ),
        ),
      );
    }

    /// The layout that lies [fromMiddle] to the right of the screen's middle.
    SplitScreenLayoutPreset layoutAt(WidgetTester tester, double fromMiddle) {
      final x = 195 + fromMiddle;
      return tester
          .widgetList<SplitScreenLayoutPreview>(
            find.byType(SplitScreenLayoutPreview),
          )
          .singleWhere((layout) {
            final rect = tester.getRect(find.byWidget(layout));
            return rect.left <= x && x <= rect.right;
          })
          .preset;
    }

    testWidgets('picks the next layout with a swipe', (tester) async {
      await pump(tester);

      await tester.drag(find.byType(PageView), const Offset(-200, 0));
      await tester.pumpAndSettle();

      expect(cubit.state.preset, SplitScreenLayoutPreset.stacked);
      expect(layoutAt(tester, 0), SplitScreenLayoutPreset.stacked);
      expect(find.text(l10n.videoEditorLayoutPresetStacked), findsOneWidget);
      expect(tappedCells, isEmpty);
    });

    testWidgets('finds the last layout before the first', (tester) async {
      await pump(tester);

      await tester.drag(find.byType(PageView), const Offset(200, 0));
      await tester.pumpAndSettle();

      expect(cubit.state.preset, SplitScreenLayoutPreset.circleBottomRight);
    });

    for (final reduceMotion in [false, true]) {
      testWidgets(
        'picks a tapped neighbour with reduced motion $reduceMotion',
        (
          tester,
        ) async {
          await pump(tester, reduceMotion: reduceMotion);
          expect(layoutAt(tester, 185), SplitScreenLayoutPreset.stacked);

          await tester.tapAt(const Offset(380, 250));
          await tester.pumpAndSettle();

          expect(cubit.state.preset, SplitScreenLayoutPreset.stacked);
          expect(layoutAt(tester, 0), SplitScreenLayoutPreset.stacked);
          expect(tappedCells, isEmpty);
        },
      );
    }

    testWidgets('picks a tapped neighbour before it is in the middle', (
      tester,
    ) async {
      await pump(tester);

      await tester.tapAt(const Offset(380, 250));
      await tester.pump(const Duration(milliseconds: 10));

      expect(cubit.state.preset, SplitScreenLayoutPreset.stacked);
      expect(layoutAt(tester, 0), SplitScreenLayoutPreset.sideBySide);
      await tester.pumpAndSettle();
      expect(cubit.state.preset, SplitScreenLayoutPreset.stacked);
      expect(layoutAt(tester, 0), SplitScreenLayoutPreset.stacked);
    });

    testWidgets('picks the layout a finger stops at on the way to a tapped '
        'neighbour', (tester) async {
      await pump(tester);

      await tester.tapAt(const Offset(380, 250));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      final finger = await tester.startGesture(const Offset(195, 250));
      await finger.moveBy(const Offset(120, 0));
      await tester.pump();
      await finger.up();
      await tester.pumpAndSettle();

      expect(cubit.state.preset, layoutAt(tester, 0));
      expect(layoutAt(tester, 0), isNot(SplitScreenLayoutPreset.stacked));
    });

    testWidgets('hands on a tap on a cell of the layout in the middle', (
      tester,
    ) async {
      await pump(tester);

      await tester.tapAt(const Offset(250, 250));

      expect(tappedCells, [1]);
      expect(cubit.state.preset, SplitScreenLayoutPreset.sideBySide);
    });

    testWidgets('moves the footage of the marked cell instead of the layouts', (
      tester,
    ) async {
      await pump(tester, marksCell: true);

      await tester.dragFrom(const Offset(120, 100), const Offset(-60, 0));
      await tester.pumpAndSettle();

      expect(cubit.state.cells.first?.alignment.x, greaterThan(0));
      expect(cubit.state.preset, SplitScreenLayoutPreset.sideBySide);
      expect(layoutAt(tester, 0), SplitScreenLayoutPreset.sideBySide);
    });

    for (final slop in [18.0, 8.0]) {
      testWidgets('zooms the footage of the marked cell with one finger still '
          'and a touch slop of $slop', (tester) async {
        tester.view.gestureSettings = GestureSettings(physicalTouchSlop: slop);
        await pump(tester, marksCell: true);

        final still = await tester.startGesture(const Offset(90, 120));
        final moving = await tester.startGesture(const Offset(110, 120));
        for (var i = 0; i < 20; i++) {
          await moving.moveBy(const Offset(3, 0));
          await tester.pump();
        }
        await moving.up();
        await still.up();
        await tester.pumpAndSettle();

        expect(cubit.state.cells.first?.zoom, greaterThan(1));
        expect(cubit.state.preset, SplitScreenLayoutPreset.sideBySide);
        expect(layoutAt(tester, 0), SplitScreenLayoutPreset.sideBySide);
      });
    }

    testWidgets('still swipes from the cells beside the marked one', (
      tester,
    ) async {
      await pump(tester, marksCell: true);

      await tester.dragFrom(const Offset(250, 100), const Offset(-200, 0));
      await tester.pumpAndSettle();

      expect(cubit.state.cells[1]?.alignment, Alignment.center);
      expect(cubit.state.preset, SplitScreenLayoutPreset.stacked);
    });

    testWidgets('shows the layouts of the clip count in use', (tester) async {
      await pump(tester);

      cubit.clipCountSelected(4);
      await tester.pumpAndSettle();
      expect(layoutAt(tester, 0), SplitScreenLayoutPreset.grid);
      expect(layoutAt(tester, 185), SplitScreenLayoutPreset.fourColumns);

      cubit.presetSelected(SplitScreenLayoutPreset.oneOverThree);
      await tester.pumpAndSettle();
      expect(layoutAt(tester, 0), SplitScreenLayoutPreset.oneOverThree);
    });

    testWidgets('comes to rest when a finger leaves a neighbour while the '
        'layouts of another clip count fade in', (tester) async {
      await pump(tester);
      final finger = await tester.startGesture(const Offset(380, 250));

      cubit.clipCountSelected(4);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await finger.up();
      await tester.pumpAndSettle();

      expect(isMoving, isFalse);
    });

    testWidgets('comes to rest when its clip count is picked again while the '
        'layouts of another one move', (tester) async {
      await pump(tester);

      cubit.clipCountSelected(4);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(const Offset(380, 250));
      await tester.pump();
      expect(cubit.state.preset, SplitScreenLayoutPreset.fourColumns);
      expect(isMoving, isTrue);
      await tester.pump(const Duration(milliseconds: 16));
      cubit.clipCountSelected(2);
      await tester.pumpAndSettle();

      expect(isMoving, isFalse);
      expect(cubit.state.preset, layoutAt(tester, 0));
    });

    testWidgets('still counts as moving when its clip count is picked again '
        'while a finger drags it', (tester) async {
      await pump(tester);
      final finger = await tester.startGesture(const Offset(120, 250));
      await finger.moveBy(const Offset(-30, 0));
      await finger.moveBy(const Offset(-10, 0));
      await tester.pump();
      expect(isMoving, isTrue);

      cubit.clipCountSelected(4);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(isMoving, isFalse);
      cubit.clipCountSelected(2);
      await tester.pump();
      expect(isMoving, isTrue);

      await finger.up();
      await tester.pumpAndSettle();
      expect(isMoving, isFalse);
    });

    testWidgets('picks the layout that came to the middle while another clip '
        'count was shown', (tester) async {
      await pump(tester);
      final finger = await tester.startGesture(const Offset(300, 250));
      await finger.moveBy(const Offset(-30, 0));
      await finger.moveBy(const Offset(-10, 0));
      await tester.pump();
      expect(cubit.state.preset, SplitScreenLayoutPreset.sideBySide);

      cubit.clipCountSelected(4);
      await tester.pump();
      await finger.moveBy(const Offset(-180, 0));
      await tester.pump(const Duration(milliseconds: 16));
      expect(cubit.state.preset.cellCount, 4);
      cubit.clipCountSelected(2);
      await tester.pump();
      await finger.up();
      await tester.pumpAndSettle();

      expect(layoutAt(tester, 0), isNot(SplitScreenLayoutPreset.sideBySide));
      expect(cubit.state.preset, layoutAt(tester, 0));
      expect(isMoving, isFalse);
    });

    testWidgets(
      'shows the last clip count when one before it was left twice during '
      'the fade',
      (tester) async {
        await pump(tester);

        for (final count in [3, 2, 4]) {
          cubit.clipCountSelected(count);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(tester.takeException(), isNull);
        }
        await tester.pumpAndSettle();

        expect(find.byType(PageView), findsOneWidget);
        expect(layoutAt(tester, 0), SplitScreenLayoutPreset.grid);
        expect(cubit.state.preset, SplitScreenLayoutPreset.grid);
        expect(isMoving, isFalse);
      },
    );

    testWidgets('keeps its name while the layouts of another clip count fade '
        'in', (tester) async {
      await pump(tester);
      cubit.presetSelected(SplitScreenLayoutPreset.stacked);
      await tester.pumpAndSettle();

      cubit.clipCountSelected(4);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text(l10n.videoEditorLayoutPresetStacked), findsOneWidget);
      expect(find.text(l10n.videoEditorLayoutPresetSideBySide), findsNothing);
    });

    testWidgets('goes on to the next layout with the keyboard', (tester) async {
      await pump(tester);
      final name = find.text(l10n.videoEditorLayoutPresetSideBySide);

      for (
        var presses = 0;
        presses < 10 && Focus.of(tester.element(name)) != primaryFocus;
        presses++
      ) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(cubit.state.preset, SplitScreenLayoutPreset.stacked);
    });

    testWidgets('gives a screen reader no tap without a name', (tester) async {
      await pump(tester);

      final taps = find.semantics.byAction(SemanticsAction.tap);
      expect(taps, findsWidgets);
      expect(
        taps.evaluate().where((node) => node.label.isEmpty),
        isEmpty,
      );
    });

    testWidgets('changes the layout by its name for a screen reader', (
      tester,
    ) async {
      await pump(tester);
      final name = find.semantics.byLabel(l10n.videoEditorLayoutTitle);
      expect(
        name,
        isSemantics(
          value: l10n.videoEditorLayoutPresetSideBySide,
          increasedValue: l10n.videoEditorLayoutPresetStacked,
          decreasedValue: l10n.videoEditorLayoutPresetCircleBottomRight,
        ),
      );

      tester.semantics.increase(name);
      await tester.pumpAndSettle();
      expect(cubit.state.preset, SplitScreenLayoutPreset.stacked);

      tester.semantics.decrease(name);
      await tester.pumpAndSettle();
      expect(cubit.state.preset, SplitScreenLayoutPreset.sideBySide);
    });
  });
}
