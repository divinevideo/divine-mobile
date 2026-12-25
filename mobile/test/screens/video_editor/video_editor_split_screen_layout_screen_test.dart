// ABOUTME: Tests for the split-screen layout screen: filling a cell from a
// ABOUTME: picker and handing the rendered layout clip back on Done

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/screens/video_editor/video_editor_split_screen_layout_screen.dart';
import 'package:openvine/widgets/color_swatch_button.dart';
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
  group(VideoEditorSplitScreenLayoutView, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late List<
      ({double cellAspectRatio, SplitScreenCellShape cellShape, int maxClips})
    >
    picks;

    setUp(() => picks = []);

    Future<List<DivineVideoClip>?> pickFromLibrary(
      BuildContext context, {
      required double cellAspectRatio,
      required SplitScreenCellShape cellShape,
      required int maxClips,
    }) async {
      picks.add((
        cellAspectRatio: cellAspectRatio,
        cellShape: cellShape,
        maxClips: maxClips,
      ));
      return [_clip('picked')];
    }

    Future<List<DivineVideoClip>?> recordNothing(
      BuildContext context, {
      required double cellAspectRatio,
      required SplitScreenCellShape cellShape,
      required int maxClips,
    }) async => null;

    SplitScreenLayoutCubit cubit({
      Future<DivineVideoClip>? rendered,
    }) => SplitScreenLayoutCubit(
      aspectRatio: model.AspectRatio.vertical,
      borderColor: const Color(0xFF000000),
      renderLayout: ({
        required cells,
        required aspectRatio,
        required backgroundColor,
        required taskId,
      }) async => await rendered ?? _clip('layout_of_${cells.single.clip.id}'),
    );

    /// Opens the view on a route of its own, so a pop hands its result to
    /// [onResult].
    Future<void> pump(
      WidgetTester tester, {
      ValueChanged<DivineVideoClip?>? onResult,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                final result = await Navigator.of(context)
                    .push<DivineVideoClip>(
                      MaterialPageRoute(
                        builder: (_) => BlocProvider(
                          create: (_) => cubit(),
                          child: VideoEditorSplitScreenLayoutView(
                            pickFromLibrary: pickFromLibrary,
                            recordWithCamera: recordNothing,
                          ),
                        ),
                      ),
                    );
                onResult?.call(result);
              },
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    /// Taps the empty cell [number] and picks Library from the sheet it opens.
    Future<void> pickFromSheet(WidgetTester tester, {int number = 1}) async {
      await tester.tap(
        find.bySemanticsLabel(
          l10n.videoEditorLayoutCellEmptySemanticLabel('$number'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.videoEditorLibraryLabel));
    }

    testWidgets('fades in while it slides up over the editor', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => VideoEditorSplitScreenLayoutScreen.push(
                context,
                aspectRatio: model.AspectRatio.vertical,
                pickFromLibrary: pickFromLibrary,
                recordWithCamera: recordNothing,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      final screen = find.byType(VideoEditorSplitScreenLayoutScreen);

      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final fade = tester.widget<FadeTransition>(
        find.ancestor(of: screen, matching: find.byType(FadeTransition)).first,
      );
      expect(fade.opacity.value, allOf(greaterThan(0), lessThan(1)));
      expect(tester.getTopLeft(screen).dy, greaterThan(0));

      await tester.pumpAndSettle();

      expect(tester.getTopLeft(screen), equals(Offset.zero));
    });

    testWidgets('opens with the original left and the reaction right', (
      tester,
    ) async {
      final original = _clip('original');
      final reaction = _clip('reaction');
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: VideoEditorSplitScreenLayoutScreen(
            aspectRatio: model.AspectRatio.square,
            initialClips: [original, reaction],
            pickFromLibrary: pickFromLibrary,
            recordWithCamera: recordNothing,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final state = tester
          .element(find.byType(VideoEditorSplitScreenLayoutView))
          .read<SplitScreenLayoutCubit>()
          .state;
      expect(state.preset, SplitScreenLayoutPreset.sideBySide);
      expect(state.activeCells.map((cell) => cell?.clip.id), [
        'original',
        'reaction',
      ]);
      expect(state.canApply, isTrue);
    });

    testWidgets('fills the selected cell with what the library picks', (
      tester,
    ) async {
      await pump(tester);
      expect(
        find.bySemanticsLabel(
          l10n.videoEditorLayoutCellEmptySemanticLabel('1'),
        ),
        findsOneWidget,
      );

      await pickFromSheet(tester);
      await tester.pumpAndSettle();

      // Side by side in a vertical video, each cell is 9:32. Every cell is
      // free, those only a bigger layout shows included.
      expect(picks.single.cellAspectRatio, closeTo(9 / 32, 1e-9));
      expect(picks.single.maxClips, 4);
      expect(
        find.bySemanticsLabel(l10n.videoEditorLayoutCellSemanticLabel('1')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          l10n.videoEditorLayoutCellEmptySemanticLabel('2'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('fills a cell with the keyboard alone', (tester) async {
      await pump(tester);
      final preview = find.byType(SplitScreenLayoutPreview);
      bool isOnCell() => find
          .ancestor(
            of: find.byElementPredicate(
              (element) => element == primaryFocus?.context,
            ),
            matching: preview,
          )
          .evaluate()
          .isNotEmpty;

      for (var presses = 0; presses < 10 && !isOnCell(); presses++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(isOnCell(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text(l10n.videoEditorLibraryLabel), findsOneWidget);
    });

    testWidgets('hands a round cell its shape for the crop guide', (
      tester,
    ) async {
      await pump(tester);
      tester
          .element(find.byType(VideoEditorSplitScreenLayoutView))
          .read<SplitScreenLayoutCubit>()
          .presetSelected(SplitScreenLayoutPreset.circleBottomRight);
      await tester.pumpAndSettle();

      await pickFromSheet(tester, number: 2);
      await tester.pumpAndSettle();

      // The picker's guide shows the circle the export cuts, not its square.
      final shape = picks.single.cellShape;
      expect(shape.isRectangle, isFalse);
      expect(
        shape,
        SplitScreenLayoutPreset.circleBottomRight.cellShapes(
          aspectRatio: 9 / 16,
          gap: 0,
        )[1],
      );
    });

    testWidgets('hands the rendered layout back on Done', (tester) async {
      DivineVideoClip? result;
      await pump(tester, onResult: (value) => result = value);

      await pickFromSheet(tester);
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(l10n.videoEditorDoneLabel),
      );
      await tester.pumpAndSettle();

      expect(result?.id, 'layout_of_picked');
      expect(find.byType(VideoEditorSplitScreenLayoutView), findsNothing);
    });

    group('with a filled cell', () {
      late SplitScreenLayoutCubit layoutCubit;

      Finder replace() =>
          find.bySemanticsLabel(l10n.videoEditorLayoutReplaceClipLabel);

      Finder anyColor() => find.byWidgetPredicate(
        (widget) => widget is ColorSwatchButton && widget.child != null,
      );

      Finder gapButton(AppLocalizations l10n) => find.widgetWithText(
        GestureDetector,
        l10n.videoEditorLayoutGapLabel,
      );

      /// The button as a screen reader finds it, which it does not while the
      /// button is hidden.
      SemanticsFinder shownReplace() =>
          find.semantics.byLabel(l10n.videoEditorLayoutReplaceClipLabel);

      /// A spot in the filled cell, away from the buttons over its middle.
      Offset filledCell(WidgetTester tester) =>
          tester
              .getRect(
                find.bySemanticsLabel(
                  l10n.videoEditorLayoutCellSemanticLabel('1'),
                ),
              )
              .bottomCenter -
          const Offset(0, 40);

      Future<void> pumpFilled(
        WidgetTester tester, {
        Size size = const Size(375, 667),
        TextScaler textScaler = TextScaler.noScaling,
        Locale locale = const Locale('en'),
        Future<DivineVideoClip>? rendered,
        SplitScreenCellPicker? recordWithCamera,
      }) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        layoutCubit = cubit(rendered: rendered)..clipsPicked([_clip('a')]);
        addTearDown(layoutCubit.close);
        layoutCubit.cellSelected(0);
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
            home: BlocProvider.value(
              value: layoutCubit,
              child: VideoEditorSplitScreenLayoutView(
                pickFromLibrary: pickFromLibrary,
                recordWithCamera: recordWithCamera ?? recordNothing,
              ),
            ),
          ),
        );
      }

      /// Taps the filled cell, which marks it.
      Future<void> mark(WidgetTester tester) async {
        await tester.tapAt(filledCell(tester));
        await tester.pumpAndSettle();
      }

      testWidgets('swaps its clip for another one', (tester) async {
        await pumpFilled(tester);
        await mark(tester);

        await tester.tap(replace());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorLibraryLabel));
        await tester.pumpAndSettle();

        expect(layoutCubit.state.cells.first?.clip.id, 'picked');
        expect(shownReplace(), findsNothing);
      });

      for (final (name, button) in [
        ('Replace', replace),
        ('the color picker', anyColor),
      ]) {
        testWidgets('opens no sheet over a layout being made, from a finger '
            'held on $name when Done is tapped', (tester) async {
          final rendered = Completer<DivineVideoClip>();
          await pumpFilled(tester, rendered: rendered.future);
          if (name == 'Replace') {
            await mark(tester);
          } else {
            await tester.tap(
              find.text(l10n.videoEditorChromaKeyBackgroundColor),
            );
            await tester.pumpAndSettle();
          }

          final finger = await tester.startGesture(
            tester.getCenter(button()),
          );
          await tester.tap(find.text(l10n.videoEditorDoneLabel));
          await tester.pump();
          expect(layoutCubit.state.isApplying, isTrue);
          await finger.up();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.byType(BottomSheet), findsNothing);
          await tester.pumpWidget(const SizedBox());
          rendered.complete(_clip('layout'));
          await tester.pump();
        });
      }

      testWidgets('makes the layout a swipe comes to rest on when Done is '
          'tapped on the way', (tester) async {
        final rendered = Completer<DivineVideoClip>();
        await pumpFilled(tester, rendered: rendered.future);

        await tester.fling(find.byType(PageView), const Offset(-60, 0), 1500);
        await tester.pump();
        expect(layoutCubit.state.preset, SplitScreenLayoutPreset.sideBySide);
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();
        expect(layoutCubit.state.isApplying, isFalse);

        for (var i = 0; i < 100 && !layoutCubit.state.isApplying; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(layoutCubit.state.isApplying, isTrue);
        expect(layoutCubit.state.preset, SplitScreenLayoutPreset.stacked);

        await tester.pumpWidget(const SizedBox());
        rendered.complete(_clip('layout'));
        await tester.pump();
      });

      testWidgets('is not made under a color picker opened after Done, while '
          'the layouts still move', (tester) async {
        await pumpFilled(tester);
        await tester.tap(find.text(l10n.videoEditorChromaKeyBackgroundColor));
        await tester.pumpAndSettle();

        await tester.fling(find.byType(PageView), const Offset(-60, 0), 1500);
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.tap(anyColor());
        await tester.pump();
        expect(layoutCubit.state.isApplying, isFalse);
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsOneWidget);
        expect(layoutCubit.state.status, SplitScreenLayoutStatus.editing);
        expect(layoutCubit.state.preset, SplitScreenLayoutPreset.stacked);
      });

      testWidgets('is not made when another clip count is picked after Done, '
          'while the layouts still move', (tester) async {
        await pumpFilled(tester);

        await tester.fling(find.byType(PageView), const Offset(-60, 0), 1500);
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.tap(find.text('3'));
        await tester.pumpAndSettle();

        expect(layoutCubit.state.status, SplitScreenLayoutStatus.editing);
        expect(layoutCubit.state.preset, SplitScreenLayoutPreset.threeColumns);
      });

      testWidgets('is not made when the layouts are swiped again after Done, '
          'while they still move', (tester) async {
        await pumpFilled(tester);

        await tester.fling(find.byType(PageView), const Offset(-60, 0), 1500);
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump(const Duration(milliseconds: 100));
        final finger = await tester.startGesture(
          tester.getCenter(find.byType(PageView)),
        );
        await tester.pump();
        await finger.moveBy(const Offset(-120, 0));
        await finger.moveBy(const Offset(-120, 0));
        await tester.pump();
        await finger.up();
        await tester.pumpAndSettle();

        expect(layoutCubit.state.status, SplitScreenLayoutStatus.editing);
        expect(
          layoutCubit.state.preset,
          isNot(SplitScreenLayoutPreset.sideBySide),
        );
      });

      testWidgets('is not made when a screen reader goes on to another layout '
          'after Done, while the layouts still move', (tester) async {
        await pumpFilled(tester);
        void goOn() => tester
            .widget<Semantics>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics && widget.properties.onIncrease != null,
              ),
            )
            .properties
            .onIncrease!();

        goOn();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        final confirmed = layoutCubit.state.preset;
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        goOn();
        await tester.pumpAndSettle();

        expect(layoutCubit.state.preset, isNot(confirmed));
        expect(layoutCubit.state.status, SplitScreenLayoutStatus.editing);
      });

      testWidgets('is not made when the gap is changed after Done, while the '
          'layouts still move', (tester) async {
        await pumpFilled(tester);
        await tester.tap(gapButton(l10n));
        await tester.pumpAndSettle();
        final gap = layoutCubit.state.gap;

        await tester.fling(find.byType(PageView), const Offset(-60, 0), 1500);
        await tester.pump();
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        final slider = tester.getRect(find.byType(DivineSlider));
        await tester.tapAt(slider.centerRight - const Offset(30, 0));
        await tester.pumpAndSettle();

        expect(layoutCubit.state.gap, isNot(gap));
        expect(layoutCubit.state.status, SplitScreenLayoutStatus.editing);
        expect(layoutCubit.state.preset, SplitScreenLayoutPreset.stacked);
      });

      testWidgets('is made when the layouts were changed on the way to '
          'another one', (tester) async {
        final rendered = Completer<DivineVideoClip>();
        await pumpFilled(tester, rendered: rendered.future);

        await tester.fling(find.byType(PageView), const Offset(-60, 0), 1500);
        await tester.pump();
        await tester.tap(find.text('3'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorDoneLabel));
        await tester.pump();

        expect(layoutCubit.state.isApplying, isTrue);
        expect(layoutCubit.state.preset, SplitScreenLayoutPreset.threeColumns);

        await tester.pumpWidget(const SizedBox());
        rendered.complete(_clip('layout'));
        await tester.pump();
      });

      testWidgets('stays when a recording for another cell comes in after it '
          'was tapped', (tester) async {
        final recording = Completer<List<DivineVideoClip>?>();
        await pumpFilled(
          tester,
          recordWithCamera: (
            context, {
            required cellAspectRatio,
            required cellShape,
            required maxClips,
          }) => recording.future,
        );
        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorLayoutCellEmptySemanticLabel('2'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorCameraLabel));
        await tester.pumpAndSettle();
        await mark(tester);
        expect(layoutCubit.state.selectedCellIndex, 0);
        final finger = await tester.startGesture(filledCell(tester));
        await finger.moveBy(const Offset(40, 0));
        await finger.moveBy(const Offset(10, 0));
        await tester.pump();

        recording.complete([_clip('recorded')]);
        await tester.pump();
        await tester.pump();
        expect(layoutCubit.state.activeCells.map((cell) => cell?.clip.id), [
          'a',
          'recorded',
        ]);

        // The finger goes on moving its footage.
        final before = layoutCubit.state.cells.first!.alignment;
        await finger.moveBy(const Offset(10, 0));
        await finger.up();
        await tester.pumpAndSettle();
        expect(layoutCubit.state.cells.first!.alignment, isNot(before));
        expect(layoutCubit.state.selectedCellIndex, 0);
        expect(shownReplace(), findsOne);
      });

      testWidgets('stays marked when it was filled again before a recording '
          'for it comes in', (tester) async {
        final recording = Completer<List<DivineVideoClip>?>();
        await pumpFilled(
          tester,
          recordWithCamera: (
            context, {
            required cellAspectRatio,
            required cellShape,
            required maxClips,
          }) => recording.future,
        );
        await mark(tester);
        await tester.tap(replace());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorCameraLabel));
        await tester.pumpAndSettle();
        await tester.tap(replace());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorLibraryLabel));
        await tester.pumpAndSettle();
        // The next empty cell was selected.
        await mark(tester);
        final finger = await tester.startGesture(filledCell(tester));
        await finger.moveBy(const Offset(40, 0));
        await finger.moveBy(const Offset(10, 0));
        await tester.pump();

        recording.complete([_clip('recorded')]);
        await tester.pump();
        await tester.pump();
        expect(layoutCubit.state.activeCells.map((cell) => cell?.clip.id), [
          'picked',
          'recorded',
        ]);

        final before = layoutCubit.state.cells.first!.alignment;
        await finger.moveBy(const Offset(10, 0));
        await finger.up();
        await tester.pumpAndSettle();
        expect(layoutCubit.state.cells.first!.alignment, isNot(before));
        expect(layoutCubit.state.selectedCellIndex, 0);
        expect(shownReplace(), findsOne);
      });

      testWidgets('stays when a recording for it comes in while another cell '
          'is given a clip', (tester) async {
        final recording = Completer<List<DivineVideoClip>?>();
        await pumpFilled(
          tester,
          recordWithCamera: (
            context, {
            required cellAspectRatio,
            required cellShape,
            required maxClips,
          }) => recording.future,
        );
        layoutCubit
          ..clipsPicked([_clip('b')], cellIndex: 1)
          ..cellSelected(0);
        await mark(tester);
        await tester.tap(replace());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorCameraLabel));
        await tester.pumpAndSettle();

        await tester.tapAt(
          tester
                  .getRect(
                    find.bySemanticsLabel(
                      l10n.videoEditorLayoutCellSemanticLabel('2'),
                    ),
                  )
                  .bottomCenter -
              const Offset(0, 40),
        );
        await tester.pumpAndSettle();
        await tester.tap(replace());
        await tester.pumpAndSettle();
        recording.complete([_clip('recorded')]);
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorLibraryLabel));
        await tester.pumpAndSettle();

        expect(layoutCubit.state.activeCells.map((cell) => cell?.clip.id), [
          'recorded',
          'picked',
        ]);
      });

      testWidgets('keeps a take that came in while its cell was being given '
          'another clip', (tester) async {
        final recording = Completer<List<DivineVideoClip>?>();
        await pumpFilled(
          tester,
          recordWithCamera: (
            context, {
            required cellAspectRatio,
            required cellShape,
            required maxClips,
          }) => recording.future,
        );
        layoutCubit.clipCountSelected(3);
        await tester.pumpAndSettle();
        layoutCubit.cellSelected(0);
        await mark(tester);
        await tester.tap(replace());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorCameraLabel));
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorLayoutCellEmptySemanticLabel('2'),
          ),
        );
        await tester.pumpAndSettle();
        recording.complete([_clip('take 1'), _clip('take 2')]);
        await tester.pumpAndSettle();
        picks.clear();
        await tester.tap(find.text(l10n.videoEditorLibraryLabel));
        await tester.pumpAndSettle();

        // Of the four cells the layouts have, both takes keep one.
        expect(picks.single.maxClips, 2);

        expect(layoutCubit.state.activeCells.map((cell) => cell?.clip.id), [
          'take 1',
          'picked',
          'take 2',
        ]);
      });

      testWidgets('keeps the takes that came in while its cell was being '
          'given another clip, once every cell is taken', (tester) async {
        final recording = Completer<List<DivineVideoClip>?>();
        await pumpFilled(
          tester,
          recordWithCamera: (
            context, {
            required cellAspectRatio,
            required cellShape,
            required maxClips,
          }) => recording.future,
        );
        await mark(tester);
        await tester.tap(replace());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorCameraLabel));
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorLayoutCellEmptySemanticLabel('2'),
          ),
        );
        await tester.pumpAndSettle();
        final takes = [for (var i = 1; i <= 4; i++) _clip('take $i')];
        recording.complete(takes);
        await tester.pumpAndSettle();
        picks.clear();
        await tester.tap(find.text(l10n.videoEditorLibraryLabel));
        await tester.pumpAndSettle();

        expect(picks, isEmpty);
        expect(find.text(l10n.videoEditorLayoutClipsDidNotFit), findsOneWidget);
        expect(
          layoutCubit.state.cells.map((cell) => cell?.clip.id),
          unorderedEquals([for (final take in takes) take.id]),
        );
      });

      testWidgets('empties it', (tester) async {
        await pumpFilled(tester);
        await mark(tester);

        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorLayoutRemoveClipLabel),
        );
        await tester.pumpAndSettle();

        expect(layoutCubit.state.cells.first, isNull);
        expect(shownReplace(), findsNothing);
      });

      testWidgets('keeps its clip when Remove goes away under a finger', (
        tester,
      ) async {
        await pumpFilled(tester);
        await mark(tester);

        final finger = await tester.startGesture(
          tester.getCenter(
            find.bySemanticsLabel(l10n.videoEditorLayoutRemoveClipLabel),
          ),
        );
        await tester.tap(gapButton(l10n));
        await tester.pumpAndSettle();
        await finger.up();
        await tester.pumpAndSettle();

        expect(layoutCubit.state.cells.first?.clip.id, 'a');
      });

      testWidgets('shows and hides its buttons on a tap', (tester) async {
        await pumpFilled(tester);
        expect(shownReplace(), findsNothing);

        await mark(tester);
        expect(shownReplace(), findsOne);

        await tester.tapAt(filledCell(tester));
        await tester.pumpAndSettle();
        expect(shownReplace(), findsNothing);
      });

      testWidgets('hides its buttons when the layout changes', (tester) async {
        await pumpFilled(tester);
        await mark(tester);

        layoutCubit.presetSelected(SplitScreenLayoutPreset.stacked);
        await tester.pumpAndSettle();
        expect(shownReplace(), findsNothing);

        layoutCubit.presetSelected(SplitScreenLayoutPreset.sideBySide);
        await tester.pumpAndSettle();
        expect(shownReplace(), findsNothing);
      });

      testWidgets('leaves the gap slider for its buttons on a tap', (
        tester,
      ) async {
        await pumpFilled(tester);
        await mark(tester);

        await tester.tap(gapButton(l10n));
        await tester.pumpAndSettle();
        expect(find.byType(DivineSlider), findsOneWidget);
        expect(shownReplace(), findsNothing);

        await mark(tester);
        expect(find.byType(DivineSlider), findsNothing);
        expect(shownReplace(), findsOne);
      });

      testWidgets('shows where a clip can come from in full, on a narrow '
          'phone at the largest text size', (tester) async {
        const locale = Locale('id');
        final indonesian = lookupAppLocalizations(locale);
        await pumpFilled(
          tester,
          size: const Size(320, 568),
          textScaler: const TextScaler.linear(3.12),
          locale: locale,
        );
        await tester.tap(
          find.bySemanticsLabel(
            indonesian.videoEditorLayoutCellEmptySemanticLabel('2'),
          ),
        );
        await tester.pumpAndSettle();

        for (final label in [
          indonesian.videoEditorLibraryLabel,
          indonesian.videoEditorCameraLabel,
        ]) {
          final text = tester.renderObject<RenderParagraph>(find.text(label));
          expect(text.didExceedMaxLines, isFalse);
          expect(tester.getRect(find.text(label)).right, lessThan(320));
        }
      });

      testWidgets('fits a long Done on a narrow phone at the largest text '
          'size', (tester) async {
        await pumpFilled(
          tester,
          size: const Size(320, 568),
          textScaler: const TextScaler.linear(3.12),
          locale: const Locale('pt'),
        );

        expect(tester.takeException(), isNull);
        final done = lookupAppLocalizations(
          const Locale('pt'),
        ).videoEditorDoneLabel;
        expect(tester.getRect(find.text(done)).right, lessThanOrEqualTo(304));
      });

      testWidgets('gives the layout most of a small phone, at the largest text '
          'size less', (tester) async {
        double layoutHeight() => tester
            .getSize(
              find.byWidgetPredicate(
                (widget) =>
                    widget is SplitScreenLayoutPreview && widget.isCurrent,
              ),
            )
            .height;

        await pumpFilled(tester);
        expect(layoutHeight(), greaterThan(667 * 0.6));

        await pumpFilled(
          tester,
          textScaler: const TextScaler.linear(3.12),
          locale: const Locale('de'),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(layoutHeight(), greaterThan(667 * 0.5));
      });
    });
  });
}
