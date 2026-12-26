// ABOUTME: Tests for the draw editor's animation settings: the gear button
// ABOUTME: and the sheet that turns frame-by-frame drawing on.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_frame_settings_sheet.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoEditorDrawFrameSettingsButton, () {
    late VideoEditorDrawBloc drawBloc;
    late _MockClipEditorBloc clipBloc;

    setUp(() {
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
    });

    /// Builds the bloc inside the test, so its events run in the widget
    /// test's zone, and opens the sheet.
    Future<void> openSheet(WidgetTester tester) async {
      // A phone screen, so the whole sheet fits.
      tester.view
        ..physicalSize = const Size(1170, 2532)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      drawBloc = VideoEditorDrawBloc();
      addTearDown(drawBloc.close);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoEditorScope(
              editorKey: GlobalKey(),
              removeAreaKey: GlobalKey(),
              originalClipAspectRatio: 9 / 16,
              bodySizeNotifier: ValueNotifier(const Size(400, 600)),
              zoomMatrixNotifier: ValueNotifier(Matrix4.identity()),
              // The playhead on frame 60.
              playTimeNotifier: ValueNotifier(const Duration(seconds: 2)),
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
                  BlocProvider<VideoEditorDrawBloc>.value(value: drawBloc),
                  BlocProvider<ClipEditorBloc>.value(value: clipBloc),
                ],
                child: const Center(
                  child: VideoEditorDrawFrameSettingsButton(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(VideoEditorDrawFrameSettingsButton));
      await tester.pumpAndSettle();
    }

    Future<void> tapIcon(WidgetTester tester, DivineIconName icon) async {
      await tester.tap(
        find.byWidgetPredicate(
          (widget) => widget is DivineIconButton && widget.icon == icon,
        ),
      );
      await tester.pumpAndSettle();
    }

    Semantics optionSemantics(
      WidgetTester tester,
      String setting,
      String value,
    ) => tester.widget<Semantics>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.properties.label ==
                l10n.videoEditorDrawOptionSemanticLabel(setting, value),
      ),
    );

    group('renders', () {
      testWidgets('the frame options inert while frame-by-frame drawing is '
          'off', (tester) async {
        await openSheet(tester);

        final frameLength = optionSemantics(
          tester,
          l10n.videoEditorDrawFrameLengthLabel,
          l10n.videoEditorStopMotionFramesCount(1),
        );
        expect(frameLength.properties.enabled, isFalse);
      });
    });

    group('interactions', () {
      testWidgets('turns frame-by-frame drawing on with the picked options '
          'on confirm', (tester) async {
        await openSheet(tester);

        await tester.tap(find.text(l10n.videoEditorDrawFrameModeLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorStopMotionFramesCount(1)));
        await tester.tap(find.text('3'));
        await tester.pump();
        await tapIcon(tester, DivineIconName.check);

        final state = drawBloc.state;
        expect(state.frameMode, isTrue);
        expect(state.frameLength, DrawFrameLength.one);
        expect(state.onionSkinFrames, 3);
        expect(state.frameIndex, 60);
      });

      testWidgets('lets a drawing stay to the end of the video', (
        tester,
      ) async {
        await openSheet(tester);

        await tester.tap(find.text(l10n.videoEditorDrawFrameModeLabel));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorDrawFrameLengthToEnd));
        await tester.pump();
        await tapIcon(tester, DivineIconName.check);

        expect(drawBloc.state.frameLength, DrawFrameLength.toEnd);
      });

      testWidgets('picks a frame option with the keyboard', (tester) async {
        await openSheet(tester);

        await tester.tap(find.text(l10n.videoEditorDrawFrameModeLabel));
        await tester.pumpAndSettle();
        Focus.of(
          tester.element(find.text(l10n.videoEditorStopMotionFramesCount(1))),
        ).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tapIcon(tester, DivineIconName.check);

        expect(drawBloc.state.frameLength, DrawFrameLength.one);
      });

      testWidgets('changes nothing when cancelled', (tester) async {
        await openSheet(tester);

        await tester.tap(find.text(l10n.videoEditorDrawFrameModeLabel));
        await tester.pumpAndSettle();
        await tapIcon(tester, DivineIconName.x);

        expect(drawBloc.state.frameMode, isFalse);
        expect(find.text(l10n.videoEditorDrawFrameModeLabel), findsNothing);
      });
    });
  });
}
