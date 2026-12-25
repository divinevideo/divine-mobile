// ABOUTME: Tests for the split-screen layout preview: cells follow the layout,
// ABOUTME: show their clip's length and poster, and rings read in both modes

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_cell_shape_widgets.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_layout_preview.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;

import '../../../helpers/contrast.dart';

DivineVideoClip _clip(String id) => DivineVideoClip(
  id: id,
  video: EditorVideo.file('/documents/$id.mp4'),
  duration: const Duration(seconds: 2),
  recordedAt: DateTime(2026),
  targetAspectRatio: .vertical,
  originalAspectRatio: 9 / 16,
);

/// Completes once [provider] has loaded its image or failed to.
///
/// Run it through `tester.runAsync` before the cell is pumped: the load
/// then happens outside the test's fake clock, and the cell's own image
/// finds the result already in the cache.
Future<void> _settled(ImageProvider provider) {
  final settled = Completer<void>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late final ImageStreamListener listener;
  void done() {
    stream.removeListener(listener);
    if (!settled.isCompleted) settled.complete();
  }

  listener = ImageStreamListener((_, _) => done(), onError: (_, _) => done());
  stream.addListener(listener);
  return settled.future;
}

void main() {
  group(SplitScreenLayoutPreview, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    Future<SplitScreenLayoutCubit> pump(
      WidgetTester tester,
      List<DivineVideoClip> clips, {
      ThemeData? theme,
      Locale? locale,
      bool isCurrent = true,
      bool marksCell = true,
      model.AspectRatio aspectRatio = .vertical,
    }) async {
      final cubit = SplitScreenLayoutCubit(
        aspectRatio: aspectRatio,
        borderColor: VineTheme.backgroundColor,
      )..clipsPicked(clips);
      cubit.cellSelected(0);
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme ?? VineTheme.theme,
          locale: locale,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child:
                  BlocSelector<
                    SplitScreenLayoutCubit,
                    SplitScreenLayoutState,
                    SplitScreenLayoutPreset
                  >(
                    selector: (state) => state.preset,
                    builder: (context, preset) => SplitScreenLayoutPreview(
                      preset: preset,
                      isCurrent: isCurrent,
                      marksCell: marksCell,
                      onCellTap: cubit.cellSelected,
                      onReplaceClip: () {},
                    ),
                  ),
            ),
          ),
        ),
      );
      return cubit;
    }

    for (final (name, theme) in [
      ('dark', VineTheme.theme),
      ('light', VineTheme.lightTheme),
    ]) {
      testWidgets('rings a marked cell at 3:1 or more in $name mode', (
        tester,
      ) async {
        await pump(tester, [_clip('a')], theme: theme);
        await tester.pumpAndSettle();
        final cell = find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  l10n.videoEditorLayoutCellSemanticLabel('1'),
        );
        final ring = tester.widget<SplitScreenCellOutline>(
          find.descendant(
            of: cell,
            matching: find.byType(SplitScreenCellOutline),
          ),
        );
        final ground = tester
            .widget<ColoredBox>(
              find.descendant(of: cell, matching: find.byType(ColoredBox)),
            )
            .color;
        final ratio = contrastRatio(ring.color, ground);

        expect(
          ratio,
          greaterThanOrEqualTo(3),
          reason: '$name: ${ratio.toStringAsFixed(2)}:1',
        );
      });
    }

    for (final (name, isCurrent, marksCell) in [
      ('while no cell is marked', true, false),
      ('on a layout beside the picked one', false, true),
    ]) {
      testWidgets('shows the bare layout $name', (tester) async {
        await pump(
          tester,
          [_clip('a'), _clip('b')],
          isCurrent: isCurrent,
          marksCell: marksCell,
        );

        expect(
          find.semantics.byLabel(l10n.videoEditorLayoutReplaceClipLabel),
          findsNothing,
        );
        expect(find.text(l10n.libraryClipDuration('2.00')), findsNothing);
        final rings = tester.widgetList<AnimatedOpacity>(
          find.ancestor(
            of: find.byType(SplitScreenCellOutline),
            matching: find.byType(AnimatedOpacity),
          ),
        );
        expect(rings, hasLength(2));
        expect(rings.map((ring) => ring.opacity), everyElement(0));
      });
    }

    testWidgets('moves the buttons aside while the footage is panned', (
      tester,
    ) async {
      final cubit = await pump(tester, [_clip('a'), _clip('b')]);
      final shownReplace = find.semantics.byLabel(
        l10n.videoEditorLayoutReplaceClipLabel,
      );
      expect(shownReplace, findsOne);

      final cell = tester.getRect(
        find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('1')),
      );
      final finger = await tester.startGesture(
        cell.topCenter + const Offset(0, 40),
      );
      await finger.moveBy(const Offset(-20, 0));
      await finger.moveBy(const Offset(-20, 0));
      await tester.pumpAndSettle();
      expect(cubit.state.cells.first?.alignment.x, greaterThan(0));
      expect(shownReplace, findsNothing);

      await finger.up();
      await tester.pumpAndSettle();
      expect(shownReplace, findsOne);
    });

    testWidgets(
      'keeps the buttons visible when another cell is tapped mid-pan',
      (tester) async {
        final cubit = await pump(tester, [_clip('a'), _clip('b')]);
        final shownReplace = find.semantics.byLabel(
          l10n.videoEditorLayoutReplaceClipLabel,
        );
        expect(shownReplace, findsOne);

        final firstCell = tester.getRect(
          find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('1')),
        );
        final secondCell = tester.getRect(
          find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('2')),
        );

        final panFinger = await tester.startGesture(
          firstCell.topCenter + const Offset(0, 40),
        );
        await panFinger.moveBy(const Offset(-20, 0));
        await panFinger.moveBy(const Offset(-20, 0));
        await tester.pumpAndSettle();
        expect(shownReplace, findsNothing);

        // Tap cell 2 with a second finger while the first is still down.
        final tapFinger = await tester.startGesture(
          secondCell.topCenter + const Offset(0, 40),
        );
        await tapFinger.up();
        await tester.pumpAndSettle();

        expect(cubit.state.selectedCellIndex, 1);
        expect(shownReplace, findsOne);

        await panFinger.up();
        await tester.pumpAndSettle();
        expect(shownReplace, findsOne);
      },
    );

    testWidgets(
      'restores the buttons after the mark is cleared mid-pan and re-marked',
      (tester) async {
        final cubit = SplitScreenLayoutCubit(
          aspectRatio: model.AspectRatio.vertical,
          borderColor: VineTheme.backgroundColor,
        )..clipsPicked([_clip('a'), _clip('b')]);
        cubit.cellSelected(0);
        addTearDown(cubit.close);

        var marksCell = true;
        late StateSetter setOuterState;
        await tester.pumpWidget(
          MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: BlocProvider.value(
                value: cubit,
                child: StatefulBuilder(
                  builder: (context, setState) {
                    setOuterState = setState;
                    return SplitScreenLayoutPreview(
                      preset: cubit.state.preset,
                      isCurrent: true,
                      marksCell: marksCell,
                      onCellTap: cubit.cellSelected,
                      onReplaceClip: () {},
                    );
                  },
                ),
              ),
            ),
          ),
        );

        final shownReplace = find.semantics.byLabel(
          l10n.videoEditorLayoutReplaceClipLabel,
        );
        expect(shownReplace, findsOne);

        final firstCell = tester.getRect(
          find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('1')),
        );
        final panFinger = await tester.startGesture(
          firstCell.topCenter + const Offset(0, 40),
        );
        await panFinger.moveBy(const Offset(-20, 0));
        await panFinger.moveBy(const Offset(-20, 0));
        await tester.pumpAndSettle();
        expect(shownReplace, findsNothing);

        // Unmark mid-pan (e.g. opening Gap/Color with a second finger).
        setOuterState(() => marksCell = false);
        await tester.pumpAndSettle();
        expect(shownReplace, findsNothing);

        await panFinger.up();
        setOuterState(() => marksCell = true);
        await tester.pumpAndSettle();
        expect(shownReplace, findsOne);
      },
    );

    testWidgets('pans the footage from a finger put down on the buttons', (
      tester,
    ) async {
      final cubit = await pump(tester, [_clip('a'), _clip('b')]);

      await tester.drag(
        find.bySemanticsLabel(l10n.videoEditorLayoutReplaceClipLabel),
        const Offset(-60, 0),
      );
      await tester.pumpAndSettle();

      expect(cubit.state.cells.first?.alignment.x, greaterThan(0));
    });

    testWidgets('leaves a marked window clear of the buttons', (tester) async {
      final cubit = await pump(tester, [_clip('a'), _clip('b')]);
      cubit
        ..presetSelected(SplitScreenLayoutPreset.circleBottomRight)
        ..cellSelected(1);
      await tester.pumpAndSettle();
      final window = tester.getRect(
        find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('2')),
      );

      for (final label in [
        l10n.videoEditorLayoutReplaceClipLabel,
        l10n.videoEditorLayoutRemoveClipLabel,
      ]) {
        final button = tester.getRect(find.bySemanticsLabel(label));
        expect(button.overlaps(window), isFalse, reason: label);
      }
    });

    testWidgets('moves the cells when the gap or the layout changes', (
      tester,
    ) async {
      final cubit = await pump(tester, [_clip('a'), _clip('b')]);
      final first = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label ==
                l10n.videoEditorLayoutCellSemanticLabel('1'),
      );
      final sideBySide = tester.getRect(first);

      cubit.gapChanged(SplitScreenLayoutGeometry.maxGap);
      await tester.pumpAndSettle();
      final withGap = tester.getRect(first);

      cubit.presetSelected(SplitScreenLayoutPreset.stacked);
      await tester.pumpAndSettle();
      final stacked = tester.getRect(first);

      expect(withGap, isNot(sideBySide));
      expect(withGap.width, lessThan(sideBySide.width));
      expect(stacked.width, greaterThan(withGap.width));
    });

    testWidgets('hands a tap off a round window to the clip under it', (
      tester,
    ) async {
      final cubit = await pump(tester, []);
      cubit.presetSelected(SplitScreenLayoutPreset.circleBottomRight);
      await tester.pump();
      final window = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  l10n.videoEditorLayoutCellEmptySemanticLabel('2'),
        ),
      );

      // The window first, so the corner tap below has a selection to move.
      await tester.tapAt(window.center);
      await tester.pump();
      expect(cubit.state.selectedCellIndex, 1);

      // The corner of the window's square lies outside its circle.
      await tester.tapAt(window.bottomRight - const Offset(3, 3));
      await tester.pump();
      expect(cubit.state.selectedCellIndex, 0);
    });

    testWidgets('hands a tap beside the round end of the buttons to the '
        'window that shows there', (tester) async {
      addTearDown(tester.view.reset);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(300, 300);
      final cubit = await pump(tester, [
        _clip('a'),
        _clip('b'),
      ], aspectRatio: .square);
      cubit
        ..presetSelected(SplitScreenLayoutPreset.circleBottomRight)
        ..gapChanged(SplitScreenLayoutGeometry.maxGap)
        ..cellSelected(0);
      await tester.pumpAndSettle();
      final remove = tester.getRect(
        find.bySemanticsLabel(l10n.videoEditorLayoutRemoveClipLabel),
      );
      final besideTheEnd = remove.bottomRight - const Offset(2, 1);
      final window = tester.getRect(
        find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('2')),
      );
      expect(
        (besideTheEnd - window.center).distance,
        lessThan(window.width / 2),
      );

      await tester.tapAt(besideTheEnd);
      await tester.pumpAndSettle();

      expect(cubit.state.selectedCellIndex, 1);
      expect(cubit.state.cells.take(2), everyElement(isNotNull));
    });

    testWidgets('hands a tap right beside a tiny circle to it', (
      tester,
    ) async {
      final cubit = await pump(tester, [
        for (final id in ['a', 'b', 'c', 'd']) _clip(id),
      ]);
      cubit
        ..presetSelected(SplitScreenLayoutPreset.threeCircles)
        ..gapChanged(SplitScreenLayoutGeometry.maxGap);
      await tester.pump();
      final circle = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label ==
                  l10n.videoEditorLayoutCellSemanticLabel('3'),
        ),
      );

      // Within a target of 24 dp, and in the ring around the circle.
      await tester.tapAt(circle.center - Offset(0, circle.height / 2 + 2));
      await tester.pump();
      expect(cubit.state.selectedCellIndex, 2);
    });

    for (final isRebuilt in [true, false]) {
      testWidgets('keeps the clip of a cell tapped while a finger is held on '
          'the remove button of another ${isRebuilt ? 'until' : 'in'} the next '
          'frame', (tester) async {
        final cubit = await pump(tester, [_clip('a'), _clip('b')]);
        await tester.pumpAndSettle();

        final held = await tester.startGesture(
          tester.getCenter(
            find.bySemanticsLabel(l10n.videoEditorLayoutRemoveClipLabel),
          ),
        );
        final other = tester.getRect(
          find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('2')),
        );
        await tester.tapAt(other.topCenter + const Offset(0, 40));
        if (isRebuilt) await tester.pump();
        expect(cubit.state.selectedCellIndex, 1);
        await held.up();
        await tester.pumpAndSettle();

        expect(cubit.state.cells.take(2), everyElement(isNotNull));
      });
    }

    for (final marksCell in [true, false]) {
      testWidgets('reads a filled cell as ${marksCell ? '' : 'not '}selected '
          'while it is ${marksCell ? '' : 'not '}marked', (tester) async {
        await pump(tester, [_clip('a'), _clip('b')], marksCell: marksCell);

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('1')),
          ),
          isSemantics(isSelected: marksCell),
        );
      });
    }

    testWidgets('labels the marked cell with how long its clip plays', (
      tester,
    ) async {
      await pump(tester, [_clip('a').copyWith(playbackSpeed: 2)]);

      expect(find.text(l10n.libraryClipDuration('1.00')), findsOneWidget);
    });

    testWidgets('shows in a small round window how long its clip plays', (
      tester,
    ) async {
      addTearDown(tester.view.reset);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(240, 427);
      final cubit = await pump(tester, [_clip('a'), _clip('b')]);
      cubit
        ..presetSelected(SplitScreenLayoutPreset.circleBottomRight)
        ..cellSelected(1);
      await tester.pumpAndSettle();
      final window = tester.getRect(
        find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('2')),
      );
      expect(window.height, lessThan(112));

      final duration = tester.getRect(
        find.text(l10n.libraryClipDuration('2.00')),
      );
      expect(window.expandToInclude(duration), window);
    });

    for (final aspectRatio in model.AspectRatio.values) {
      for (final gap in [0.0, SplitScreenLayoutGeometry.maxGap]) {
        testWidgets('never lays the buttons over how long a clip plays in a '
            '${aspectRatio.name} video with a gap of $gap', (tester) async {
          addTearDown(tester.view.reset);
          tester.view.devicePixelRatio = 1;
          final duration = find.text(l10n.libraryClipDuration('2.00'));
          final cubit = await pump(tester, [
            for (final id in ['a', 'b', 'c', 'd']) _clip(id),
          ], aspectRatio: aspectRatio);
          cubit.gapChanged(gap);

          var shown = 0;
          for (var height = 240.0; height <= 560; height += 20) {
            tester.view.physicalSize = Size(height * aspectRatio.value, height);
            for (final preset in SplitScreenLayoutPreset.values) {
              cubit.presetSelected(preset);
              for (var index = 0; index < preset.cellCount; index++) {
                cubit.cellSelected(index);
                await tester.pumpAndSettle();
                if (duration.evaluate().isEmpty) continue;
                shown++;
                for (final label in [
                  l10n.videoEditorLayoutReplaceClipLabel,
                  l10n.videoEditorLayoutRemoveClipLabel,
                ]) {
                  expect(
                    tester
                        .getRect(find.bySemanticsLabel(label))
                        .overlaps(tester.getRect(duration)),
                    isFalse,
                    reason: '$label in cell $index of $preset, $height high',
                  );
                }
              }
            }
          }
          expect(shown, greaterThan(0));
        });
      }
    }

    testWidgets('shows how long a clip plays only where a cell has room for '
        'it', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      final duration = find.text(l10n.libraryClipDuration('2.00'));
      final cubit = await pump(tester, [
        for (final id in ['a', 'b', 'c', 'd']) _clip(id),
      ]);
      cubit.presetSelected(SplitScreenLayoutPreset.fourColumns);

      Future<void> showOn(Size size, {required double gap}) async {
        tester.view.physicalSize = size;
        cubit
          ..gapChanged(gap)
          ..cellSelected(0);
        await tester.pumpAndSettle();
      }

      await showOn(const Size(360, 640), gap: 0);
      final cell = tester.getRect(
        find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('1')),
      );
      expect(cell.expandToInclude(tester.getRect(duration)), cell);

      await showOn(
        const Size(240, 427),
        gap: SplitScreenLayoutGeometry.maxGap,
      );
      expect(duration, findsNothing);
    });

    testWidgets('keeps a length that is written out longer inside a narrow '
        'cell', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(243, 432);
      const locale = Locale('vi');
      final vietnamese = lookupAppLocalizations(locale);
      final cubit = await pump(tester, [
        for (final id in ['a', 'b', 'c', 'd']) _clip(id),
      ], locale: locale);
      cubit
        ..presetSelected(SplitScreenLayoutPreset.fourColumns)
        ..gapChanged(0)
        ..cellSelected(0);
      await tester.pumpAndSettle();

      final cell = tester.getRect(
        find.bySemanticsLabel(
          vietnamese.videoEditorLayoutCellSemanticLabel('1'),
        ),
      );
      final duration = tester.getRect(
        find.text(vietnamese.libraryClipDuration('2.00')),
      );
      expect(cell.expandToInclude(duration), cell);
    });

    testWidgets('labels a short stop-motion set with its looped length', (
      tester,
    ) async {
      // A pick drops stills whose files are gone, so these have to exist.
      final directory = Directory.systemTemp.createTempSync('layout_set');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/still.jpg')..writeAsBytesSync([0]);
      final still = StopMotionClipFrame(
        path: file.path,
        duration: const Duration(milliseconds: 100),
      );
      await pump(tester, [
        DivineVideoClip(
          id: 'set',
          stopMotionFrames: [still, still, still],
          duration: const Duration(milliseconds: 300),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
        ),
      ]);

      expect(find.text(l10n.libraryClipDuration('1.20')), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.value == l10n.libraryClipDuration('1.20'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows a poster that can be decoded', (tester) async {
      final directory = Directory.systemTemp.createTempSync('layout_poster');
      addTearDown(() => directory.deleteSync(recursive: true));
      final poster = File('${directory.path}/poster.png');
      await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        ui.Canvas(recorder).drawColor(const Color(0xFF00FF00), BlendMode.src);
        final image = await recorder.endRecording().toImage(9, 16);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        poster.writeAsBytesSync(png!.buffer.asUint8List());
      });
      addTearDown(
        () => PaintingBinding.instance.imageCache.evict(FileImage(poster)),
      );

      await tester.runAsync(() => _settled(FileImage(poster)));
      await pump(tester, [_clip('a').copyWith(thumbnailPath: poster.path)]);
      await tester.pump();

      expect(
        find.byWidgetPredicate(
          (widget) => widget is RawImage && widget.image != null,
        ),
        findsOneWidget,
      );
    });
  });
}
