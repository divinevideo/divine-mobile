// ABOUTME: Tests the censor bar of the draw editor: its tool cards, the
// ABOUTME: strength slider, and that both fit the bar at a larger text size.

import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/editor_censor_area.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_censor_tools.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _MockVideoEditorDrawBloc
    extends MockBloc<VideoEditorDrawEvent, VideoEditorDrawState>
    implements VideoEditorDrawBloc {}

class _MockEditor extends Mock implements ProImageEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockEditor';
}

class _MockPaintEditorKey extends Mock implements GlobalKey<PaintEditorState> {}

class _MockPaintEditor extends Mock implements PaintEditorState {
  @override
  String toString({DiagnosticLevel minLevel = DiagnosticLevel.info}) =>
      '_MockPaintEditor';
}

class _Clips extends ClipManagerNotifier {
  @override
  ClipManagerState build() => ClipManagerState(
    clips: [
      DivineVideoClip(
        id: 'clip',
        video: EditorVideo.file('/documents/clip.mp4'),
        duration: const Duration(seconds: 5),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
        thumbnailPath: '/documents/clip.jpg',
      ),
    ],
  );
}

void main() {
  group(VideoEditorDrawCensorTools, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    /// Pumps the bar at the height the editor gives it, in [state].
    Future<_MockVideoEditorDrawBloc> pumpBar(
      WidgetTester tester, {
      VideoEditorDrawState state = const VideoEditorDrawState(
        selectedTool: .blur,
      ),
      Locale locale = const Locale('en'),
      ValueChanged<DrawToolType>? onToolSelected,
      ProImageEditorState? editor,
    }) async {
      final bloc = _MockVideoEditorDrawBloc();
      when(() => bloc.state).thenReturn(state);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [clipManagerProvider.overrideWith(_Clips.new)],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: BlocProvider<VideoEditorDrawBloc>.value(
                  value: bloc,
                  child: VideoEditorScope(
                    editorKey: GlobalKey(),
                    editorOverride: editor,
                    removeAreaKey: GlobalKey(),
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
                    child: SizedBox(
                      height: VideoEditorDrawCensorTools.height,
                      child: VideoEditorDrawCensorTools(
                        onToolSelected: onToolSelected ?? (_) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return bloc;
    }

    group('renders', () {
      testWidgets(
        'a long German tool name whole and within the bar at a larger text '
        'size',
        (tester) async {
          tester.view.physicalSize = const Size(375, 667);
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 1.65;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          await pumpBar(tester, locale: const Locale('de'));

          final name = lookupAppLocalizations(
            const Locale('de'),
          ).videoEditorBlurLabel;
          expect(
            tester
                .renderObject<RenderParagraph>(find.text(name))
                .didExceedMaxLines,
            isFalse,
          );
          expect(tester.takeException(), isNull);
        },
      );

      // Pixelate is selected, so this also covers that the slider changes the
      // card of the other tool.
      testWidgets('the blur card as strong as an area at the slider', (
        tester,
      ) async {
        ui.ImageFilter cardFilter() => tester
            .widget<ImageFiltered>(find.byType(ImageFiltered))
            .imageFilter;
        ui.ImageFilter blurAt(double intensity) {
          // The card shows the canvas's whole width, 225 at a 400 wide body.
          final scale = tester.getSize(find.byType(ImageFiltered)).width / 225;
          final sigma = censorStrengthOf(PaintMode.blur, intensity) * scale;
          return ui.ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.clamp,
          );
        }

        await pumpBar(
          tester,
          state: const VideoEditorDrawState(
            selectedTool: .pixelate,
            censorIntensity: 0.2,
          ),
        );
        expect(cardFilter(), blurAt(0.2));

        await pumpBar(
          tester,
          state: const VideoEditorDrawState(
            selectedTool: .pixelate,
            censorIntensity: 0.9,
          ),
        );
        expect(cardFilter(), blurAt(0.9));
      });

      // Opening the tool hides the timeline, so the canvas on screen is larger
      // than the main editor's, where an area's strength counts.
      testWidgets('the blur card as strong as an area in the main editor', (
        tester,
      ) async {
        const mainCanvas = Size(90, 160);
        final editor = _MockEditor();
        final paintEditorKey = _MockPaintEditorKey();
        final paintEditor = _MockPaintEditor();
        when(() => editor.paintEditor).thenReturn(paintEditorKey);
        when(() => paintEditorKey.currentState).thenReturn(paintEditor);
        when(() => paintEditor.mainBodySize).thenReturn(mainCanvas);

        await pumpBar(tester, editor: editor);

        final card = find.byType(ImageFiltered);
        final sigma =
            censorStrengthOf(PaintMode.blur, 0.5) *
            tester.getSize(card).width /
            mainCanvas.width;
        expect(
          tester.widget<ImageFiltered>(card).imageFilter,
          ui.ImageFilter.blur(
            sigmaX: sigma,
            sigmaY: sigma,
            tileMode: TileMode.clamp,
          ),
        );
      });

      testWidgets('which tool is selected for screen readers', (tester) async {
        await pumpBar(tester);

        expect(
          tester.getSemantics(find.bySemanticsLabel(l10n.videoEditorBlurLabel)),
          isSemantics(
            label: l10n.videoEditorBlurLabel,
            isButton: true,
            isSelected: true,
          ),
        );
      });
    });

    group('interactions', () {
      testWidgets('a tap on a card reports its tool', (tester) async {
        final picked = <DrawToolType>[];
        await pumpBar(
          tester,
          state: const VideoEditorDrawState(selectedTool: .pixelate),
          onToolSelected: picked.add,
        );

        await tester.tap(find.bySemanticsLabel(l10n.videoEditorBlurLabel));

        expect(picked, [DrawToolType.blur]);
      });

      testWidgets('the slider shows the strength', (
        tester,
      ) async {
        await pumpBar(
          tester,
          state: const VideoEditorDrawState(
            selectedTool: .pixelate,
            censorIntensity: 0.8,
          ),
        );

        final slider = tester.widget<DivineSlider>(find.byType(DivineSlider));
        expect(slider.value, 0.8);
        expect(slider.semanticLabel, l10n.videoEditorEffectSettingStrength);
        expect(find.text('80%'), findsOneWidget);
      });

      testWidgets('the slider sets the strength of the area drawn last', (
        tester,
      ) async {
        final editor = _MockEditor();
        final paintEditorKey = _MockPaintEditorKey();
        final paintEditor = _MockPaintEditor();
        when(() => editor.paintEditor).thenReturn(paintEditorKey);
        when(() => paintEditorKey.currentState).thenReturn(paintEditor);
        final bloc = await pumpBar(tester, editor: editor);

        tester.widget<DivineSlider>(find.byType(DivineSlider)).onChanged!(0.3);

        verify(
          () => bloc.add(const VideoEditorDrawCensorIntensityChanged(0.3)),
        ).called(1);
        verify(
          () => paintEditor.setCensorStrength(
            censorStrengthOf(PaintMode.blur, 0.3),
          ),
        ).called(1);
      });
    });
  });
}
