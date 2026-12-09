// ABOUTME: Tests for VideoEditorDrawFrameBar: the frame drawn on, counted on
// ABOUTME: the timeline, and the arrows that move it one frame on or back.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_frame_bar.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const videoDuration = Duration(seconds: 5);

  group(VideoEditorDrawFrameBar, () {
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
              duration: videoDuration,
              recordedAt: DateTime(2026),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
        ),
      );
    });

    /// Builds the bloc inside the test, so its events run in the widget
    /// test's zone; with [frameLength], draws frame by frame from [frame].
    Future<void> pumpBar(
      WidgetTester tester, {
      int frame = 79,
      DrawFrameLength? frameLength,
    }) async {
      drawBloc = VideoEditorDrawBloc();
      addTearDown(drawBloc.close);
      if (frameLength != null) {
        drawBloc.add(
          VideoEditorDrawFrameSettingsChanged(
            (enabled: true, frameLength: frameLength, onionSkinFrames: 1),
            playhead: drawVideoFrameStart(frame),
            timeline: DrawFrameTimeline.fromClips(clipBloc.state.clips),
          ),
        );
      }
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MultiBlocProvider(
              providers: [
                BlocProvider<VideoEditorDrawBloc>.value(value: drawBloc),
                BlocProvider<ClipEditorBloc>.value(value: clipBloc),
              ],
              child: const Center(child: VideoEditorDrawFrameBar()),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Finder semanticsLabelled(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

    Finder indicator(String current, String total) =>
        find.text(l10n.videoEditorDrawFrameIndicator(current, total));

    group('renders', () {
      testWidgets('nothing while frame-by-frame drawing is off', (
        tester,
      ) async {
        await pumpBar(tester);

        expect(indicator('1', '150'), findsNothing);
      });

      testWidgets('the frame drawn on, of the frames of the timeline', (
        tester,
      ) async {
        await pumpBar(tester, frameLength: .two);

        expect(indicator('80', '150'), findsOneWidget);
      });

      testWidgets('the previous arrow disabled on the first frame', (
        tester,
      ) async {
        await pumpBar(tester, frame: 0, frameLength: .two);

        expect(
          tester
              .widget<Semantics>(
                semanticsLabelled(
                  l10n.videoEditorDrawPreviousFrameSemanticLabel,
                ),
              )
              .properties
              .enabled,
          isFalse,
        );
      });
    });

    group('interactions', () {
      testWidgets('the next arrow moves on by one frame', (tester) async {
        await pumpBar(tester, frameLength: .two);

        await tester.tap(
          semanticsLabelled(l10n.videoEditorDrawNextFrameSemanticLabel),
        );
        await tester.pump();

        expect(indicator('81', '150'), findsOneWidget);
      });

      testWidgets('the previous arrow moves back by one frame', (tester) async {
        await pumpBar(tester, frameLength: .three);

        await tester.tap(
          semanticsLabelled(l10n.videoEditorDrawPreviousFrameSemanticLabel),
        );
        await tester.pump();

        expect(indicator('79', '150'), findsOneWidget);
      });
    });
  });
}
