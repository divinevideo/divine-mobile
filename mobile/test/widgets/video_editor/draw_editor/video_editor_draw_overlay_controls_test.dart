// ABOUTME: Tests for VideoEditorDrawOverlayControls widget.
// ABOUTME: Validates top bar buttons (Close, Undo, Redo, Done), the sliders
// ABOUTME: and the brush preview.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_brush_preview.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_frame_bar.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_frame_settings_sheet.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_overlay_controls.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_vertical_slider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class MockVideoEditorDrawBloc
    extends MockBloc<VideoEditorDrawEvent, VideoEditorDrawState>
    implements VideoEditorDrawBloc {}

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final l10n = lookupAppLocalizations(const Locale('en'));
  final closeLabel = l10n.videoEditorDiscardToolChangesSemanticLabel(
    l10n.videoEditorDrawLabel,
  );
  final doneLabel = l10n.videoEditorApplyToolChangesSemanticLabel(
    l10n.videoEditorDrawLabel,
  );

  group('VideoEditorDrawOverlayControls', () {
    late MockVideoEditorDrawBloc mockBloc;
    late _MockVideoEditorMainBloc mainBloc;
    late _MockClipEditorBloc clipBloc;

    setUp(() {
      mockBloc = MockVideoEditorDrawBloc();
      mainBloc = _MockVideoEditorMainBloc();
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
      clipBloc = _MockClipEditorBloc();
      when(() => clipBloc.state).thenReturn(
        ClipEditorState(
          clips: [
            DivineVideoClip(
              id: 'clip',
              video: EditorVideo.file('/documents/clip.mp4'),
              duration: const Duration(seconds: 5),
              recordedAt: DateTime(2026),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
        ),
      );

      when(() => mockBloc.state).thenReturn(const VideoEditorDrawState());
      when(() => mockBloc.stream).thenAnswer((_) => const Stream.empty());
    });

    Widget buildWidget({
      GlobalKey? canvasBodyKey,
      Widget canvas = const SizedBox.shrink(),
      bool disableAnimations = false,
      double width = 400,
      double height = 600,
      TextScaler textScaler = TextScaler.noScaling,
      Locale? locale,
    }) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: locale,
        builder: (context, child) => MediaQuery(
          data:
              MediaQuery.of(
                context,
              ).copyWith(
                disableAnimations: disableAnimations,
                textScaler: textScaler,
              ),
          child: child!,
        ),
        home: Scaffold(
          body: VideoEditorScope(
            editorKey: GlobalKey(),
            removeAreaKey: GlobalKey(),
            canvasBodyKey: canvasBodyKey,
            originalClipAspectRatio: 9 / 16,
            bodySizeNotifier: ValueNotifier(const Size(400, 600)),
            zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
            playTimeNotifier: ValueNotifier(Duration.zero),
            playheadAdvancingNotifier: ValueNotifier<bool>(false),
            fromLibrary: false,
            onOpenCamera: () {},
            onOpenClipsEditor: () {},
            onAddStickers: () {},
            onOpenMusicLibrary: () {},
            onOpenVoiceOver: () {},
            onOpenCaptions: () {},
            onOpenEffects: () {},
            onAddEditTextLayer: ([layer]) async => null,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<VideoEditorDrawBloc>.value(value: mockBloc),
                BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
                BlocProvider<ClipEditorBloc>.value(value: clipBloc),
              ],
              child: Stack(
                children: [
                  canvas,
                  SizedBox(
                    width: width,
                    height: height,
                    child: const VideoEditorDrawOverlayControls(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    group('Close button', () {
      testWidgets('renders with correct semantics', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == closeLabel,
          ),
          findsOneWidget,
        );
      });

      testWidgets('names the censor tool while hiding areas', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(selectedTool: .blur));
        await tester.pumpWidget(buildWidget());

        final censorCloseLabel = l10n
            .videoEditorDiscardToolChangesSemanticLabel(
              l10n.videoEditorCensorLabel,
            );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label == censorCloseLabel,
          ),
          findsOneWidget,
        );
      });
    });

    group('Undo button', () {
      testWidgets('renders with correct semantics', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Undo',
          ),
          findsOneWidget,
        );
      });

      testWidgets('is disabled when canUndo is false', (tester) async {
        when(() => mockBloc.state).thenReturn(const VideoEditorDrawState());

        await tester.pumpWidget(buildWidget());
        await tester.pump();

        final semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Undo',
          ),
        );
        expect(semantics.properties.enabled, isFalse);
      });

      testWidgets('is enabled when canUndo is true', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(canUndo: true));

        await tester.pumpWidget(buildWidget());
        await tester.pump();

        final semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Undo',
          ),
        );
        expect(semantics.properties.enabled, isTrue);
      });
    });

    group('Redo button', () {
      testWidgets('renders with correct semantics', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Redo',
          ),
          findsOneWidget,
        );
      });

      testWidgets('is disabled when canRedo is false', (tester) async {
        when(() => mockBloc.state).thenReturn(const VideoEditorDrawState());

        await tester.pumpWidget(buildWidget());
        await tester.pump();

        final semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Redo',
          ),
        );
        expect(semantics.properties.enabled, isFalse);
      });

      testWidgets('is enabled when canRedo is true', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(canRedo: true));

        await tester.pumpWidget(buildWidget());
        await tester.pump();

        final semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Redo',
          ),
        );
        expect(semantics.properties.enabled, isTrue);
      });
    });

    group('Done button', () {
      testWidgets('renders with correct semantics', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == doneLabel,
          ),
          findsOneWidget,
        );
      });

      testWidgets('is marked as a button', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pump();

        final semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == doneLabel,
          ),
        );
        expect(semantics.properties.button, isTrue);
      });
    });

    group('Brush size slider', () {
      testWidgets('shows the brush size of the selected drawing tool', (
        tester,
      ) async {
        const state = VideoEditorDrawState(
          selectedTool: DrawToolType.marker,
          strokeWidths: {DrawToolType.marker: 20.0},
        );
        when(() => mockBloc.state).thenReturn(state);
        await tester.pumpWidget(buildWidget());

        final slider = tester.widget<VideoEditorVerticalSlider>(
          find.byType(VideoEditorVerticalSlider),
        );
        expect(slider.value, state.brushSize);
        expect(slider.semanticLabel, l10n.videoEditorBrushSizeSemanticLabel);
      });

      testWidgets('reports a new brush size', (tester) async {
        await tester.pumpWidget(buildWidget());

        tester
            .widget<VideoEditorVerticalSlider>(
              find.byType(VideoEditorVerticalSlider),
            )
            .onChanged(0.3);

        verify(
          () => mockBloc.add(const VideoEditorDrawBrushSizeChanged(0.3)),
        ).called(1);
      });
    });

    group('Brush preview', () {
      final preview = find.byType(VideoEditorDrawBrushPreview);

      Future<TestGesture> dragSlider(WidgetTester tester) async {
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(VideoEditorVerticalSlider)),
        );
        await gesture.moveBy(const Offset(0, -40));
        await tester.pump();
        return gesture;
      }

      BoxDecoration previewDecoration(WidgetTester tester) =>
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: preview,
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;

      testWidgets(
        'shows a dot as thick as the next stroke in the middle of the canvas',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            const VideoEditorDrawState(
              selectedTool: DrawToolType.marker,
              selectedColor: VineTheme.accentPink,
              strokeWidths: {DrawToolType.marker: 20.0},
            ),
          );
          final canvasBodyKey = GlobalKey();
          // Laid out apart from the controls, as in the editor.
          final canvas = Positioned(
            top: 80,
            width: 400,
            height: 600,
            child: SizedBox.expand(key: canvasBodyKey),
          );
          await tester.pumpWidget(
            buildWidget(canvasBodyKey: canvasBodyKey, canvas: canvas),
          );
          expect(preview, findsNothing);

          final gesture = await dragSlider(tester);

          expect(tester.getSize(preview), const Size.square(20));
          expect(
            tester.getCenter(preview),
            tester.getCenter(find.byKey(canvasBodyKey)),
          );
          expect(
            previewDecoration(tester).color,
            VineTheme.accentPink.withValues(alpha: 0.7),
          );
          await gesture.up();
        },
      );

      testWidgets('outlines the area the eraser erases', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const VideoEditorDrawState(selectedTool: DrawToolType.eraser),
        );
        await tester.pumpWidget(buildWidget());

        final gesture = await dragSlider(tester);

        final decoration = previewDecoration(tester);
        expect(decoration.color, isNull);
        expect(decoration.border, isNotNull);
        await gesture.up();
      });

      testWidgets('fades out after the slider is released', (tester) async {
        await tester.pumpWidget(buildWidget());
        final gesture = await dragSlider(tester);

        await gesture.up();
        await tester.pump();
        expect(preview, findsOneWidget);

        await tester.pumpAndSettle();
        expect(preview, findsNothing);
      });

      testWidgets('disappears at once under reduced motion', (tester) async {
        await tester.pumpWidget(buildWidget(disableAnimations: true));
        final gesture = await dragSlider(tester);
        expect(preview, findsOneWidget);

        await gesture.up();
        await tester.pump();

        expect(preview, findsNothing);
      });
    });

    group('Animation', () {
      Finder nextArrow() =>
          find.bySemanticsLabel(l10n.videoEditorDrawNextFrameSemanticLabel);
      Finder previousArrow() =>
          find.bySemanticsLabel(l10n.videoEditorDrawPreviousFrameSemanticLabel);

      /// Pumps [widget] and returns the errors it reported, so a test can
      /// tell the frame bar's from the top toolbar's, which overflows a
      /// narrow preview on its own.
      Future<List<FlutterErrorDetails>> pumpCollectingErrors(
        WidgetTester tester,
        Widget widget,
      ) async {
        final errors = <FlutterErrorDetails>[];
        final previous = FlutterError.onError;
        FlutterError.onError = errors.add;
        try {
          await tester.pumpWidget(widget);
        } finally {
          FlutterError.onError = previous;
        }
        return errors;
      }

      Iterable<FlutterErrorDetails> errorsFromFrameBar(
        List<FlutterErrorDetails> errors,
      ) => errors.where(
        (error) => error.toString().contains('VideoEditorDrawFrameBar'),
      );

      testWidgets('sits its settings and frame bar just above the bottom '
          'bar', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(frameMode: true));
        await tester.pumpWidget(buildWidget());

        final settings = tester.getRect(
          find.byType(VideoEditorDrawFrameSettingsButton),
        );
        final frameBar = tester.getRect(find.byType(VideoEditorDrawFrameBar));
        expect(settings.bottom, 600 - 12);
        expect(settings.right, 400 - 16);
        expect(frameBar.bottom, 600 - 12);
        expect(frameBar.center.dx, 200);
      });

      for (final (width, textScale) in [
        (225.0, 1.0),
        (265.0, 3.0),
        (210.0, 3.0),
      ]) {
        testWidgets('keeps the settings and both full-size frame arrows apart '
            'on a ${width.round()} wide preview at ${textScale}x text', (
          tester,
        ) async {
          when(
            () => mockBloc.state,
          ).thenReturn(const VideoEditorDrawState(frameMode: true));
          final errors = await pumpCollectingErrors(
            tester,
            buildWidget(
              width: width,
              textScaler: TextScaler.linear(textScale),
            ),
          );

          final settings = tester.getRect(
            find.byType(VideoEditorDrawFrameSettingsButton),
          );
          final previous = tester.getRect(previousArrow());
          final next = tester.getRect(nextArrow());
          for (final arrow in [previous, next]) {
            expect(arrow.width, greaterThanOrEqualTo(48));
            expect(arrow.height, greaterThanOrEqualTo(48));
            expect(arrow.overlaps(settings), isFalse);
          }
          expect(previous.left, greaterThanOrEqualTo(0));
          expect(next.right, lessThanOrEqualTo(width));
          expect(settings.right, lessThanOrEqualTo(width));
          expect(errorsFromFrameBar(errors), isEmpty);
        });
      }

      for (final locale in [const Locale('en'), const Locale('ar')]) {
        testWidgets('keeps the settings clear of the brush size slider on a '
            'short, narrow preview in $locale', (tester) async {
          when(
            () => mockBloc.state,
          ).thenReturn(const VideoEditorDrawState(frameMode: true));
          await pumpCollectingErrors(
            tester,
            buildWidget(
              width: 210,
              height: 373,
              textScaler: const TextScaler.linear(3),
              locale: locale,
            ),
          );

          final settings = tester.getRect(
            find.byType(VideoEditorDrawFrameSettingsButton),
          );
          final slider = tester.getRect(
            find.byType(VideoEditorVerticalSlider),
          );
          expect(settings.overlaps(slider), isFalse);
        });
      }

      testWidgets('keeps the brush size slider clear of the bottom bar', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());

        final slider = tester.getRect(find.byType(VideoEditorVerticalSlider));
        expect(
          slider.center.dy,
          closeTo((600 - VideoEditorConstants.bottomBarHeight) / 2, 1),
        );
      });

      testWidgets('is not offered while hiding areas', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(selectedTool: .blur));
        await tester.pumpWidget(buildWidget());

        expect(find.byType(VideoEditorDrawFrameSettingsButton), findsNothing);
        expect(find.byType(VideoEditorDrawFrameBar), findsNothing);
      });

      testWidgets('shows the frame bar while drawing frame by frame', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        when(() => mockBloc.state).thenReturn(
          const VideoEditorDrawState(frameMode: true, frameIndex: 79),
        );
        await tester.pumpWidget(buildWidget());

        expect(
          find.text(l10n.videoEditorDrawFrameIndicator('80', '150')),
          findsOneWidget,
        );
      });
    });

    group('Hiding areas', () {
      final hint = find.text(l10n.videoEditorCensorHint);

      testWidgets('shows no slider over the picture', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(selectedTool: .blur));
        await tester.pumpWidget(buildWidget());

        expect(find.byType(VideoEditorVerticalSlider), findsNothing);
      });

      testWidgets('says how until the first area is drawn', (tester) async {
        final states = StreamController<VideoEditorDrawState>.broadcast();
        addTearDown(states.close);
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(selectedTool: .blur));
        when(() => mockBloc.stream).thenAnswer((_) => states.stream);
        await tester.pumpWidget(buildWidget());
        expect(hint, findsOneWidget);

        const withArea = VideoEditorDrawState(
          selectedTool: .blur,
          canUndo: true,
        );
        when(() => mockBloc.state).thenReturn(withArea);
        states.add(withArea);
        await tester.pumpAndSettle();

        expect(hint, findsNothing);
      });

      testWidgets('lets an area start under the hint', (tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(selectedTool: .blur));
        var touches = 0;
        await tester.pumpWidget(
          buildWidget(
            canvas: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => touches++,
              child: const SizedBox(width: 400, height: 600),
            ),
          ),
        );

        await tester.tapAt(tester.getCenter(hint));

        expect(touches, 1);
      });

      testWidgets('the hint is not shown while drawing', (tester) async {
        await tester.pumpWidget(buildWidget());

        expect(hint, findsNothing);
      });
    });

    group('State updates', () {
      testWidgets('updates when canUndo changes', (tester) async {
        final controller = StreamController<VideoEditorDrawState>.broadcast();

        when(() => mockBloc.state).thenReturn(const VideoEditorDrawState());
        when(() => mockBloc.stream).thenAnswer((_) => controller.stream);

        await tester.pumpWidget(buildWidget());
        await tester.pump();

        // Initial state - undo disabled
        var semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Undo',
          ),
        );
        expect(semantics.properties.enabled, isFalse);

        // Update state
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(canUndo: true));
        controller.add(const VideoEditorDrawState(canUndo: true));
        await tester.pumpAndSettle();

        semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Undo',
          ),
        );
        expect(semantics.properties.enabled, isTrue);

        await controller.close();
      });

      testWidgets('updates when canRedo changes', (tester) async {
        final controller = StreamController<VideoEditorDrawState>.broadcast();

        when(() => mockBloc.state).thenReturn(const VideoEditorDrawState());
        when(() => mockBloc.stream).thenAnswer((_) => controller.stream);

        await tester.pumpWidget(buildWidget());
        await tester.pump();

        // Initial state - redo disabled
        var semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Redo',
          ),
        );
        expect(semantics.properties.enabled, isFalse);

        // Update state
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoEditorDrawState(canRedo: true));
        controller.add(const VideoEditorDrawState(canRedo: true));
        await tester.pumpAndSettle();

        semantics = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics && widget.properties.label == 'Redo',
          ),
        );
        expect(semantics.properties.enabled, isTrue);

        await controller.close();
      });
    });
  });
}
