// ABOUTME: Tests for VideoEditorDrawFrameSync: the playhead moves to the frame
// ABOUTME: drawn on while the draw editor draws frame by frame.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_draw_frame_sync.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

void main() {
  const videoDuration = Duration(seconds: 5);
  const DrawFrameSettings frameByFrame = (
    enabled: true,
    frameLength: .two,
    onionSkinFrames: 1,
  );

  group(VideoEditorDrawFrameSync, () {
    late VideoEditorDrawBloc drawBloc;
    late _MockVideoEditorMainBloc mainBloc;
    late _MockClipEditorBloc clipBloc;

    DrawFrameTimeline timeline() =>
        DrawFrameTimeline.fromClips(clipBloc.state.clips);

    setUpAll(() {
      registerFallbackValue(const VideoEditorSeekRequested(Duration.zero));
    });

    setUp(() {
      mainBloc = _MockVideoEditorMainBloc();
      when(() => mainBloc.state).thenReturn(const VideoEditorMainState());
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
    /// test's zone.
    Future<void> pumpSync(WidgetTester tester) async {
      drawBloc = VideoEditorDrawBloc();
      addTearDown(drawBloc.close);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: VideoEditorScope(
            editorKey: GlobalKey(),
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
            child: MultiBlocProvider(
              providers: [
                BlocProvider<VideoEditorDrawBloc>.value(value: drawBloc),
                BlocProvider<VideoEditorMainBloc>.value(value: mainBloc),
                BlocProvider<ClipEditorBloc>.value(value: clipBloc),
              ],
              child: const VideoEditorDrawFrameSync(),
            ),
          ),
        ),
      );
    }

    testWidgets('moves the playhead into the frame frame-by-frame drawing '
        'starts on', (tester) async {
      await pumpSync(tester);

      drawBloc.add(
        VideoEditorDrawFrameSettingsChanged(
          frameByFrame,
          playhead: drawVideoFrameStart(79),
          timeline: timeline(),
        ),
      );
      await tester.pump();

      final playhead = drawFramePlayhead(79, videoDuration);
      verifyInOrder([
        () => mainBloc.add(VideoEditorPositionChanged(playhead)),
        () => mainBloc.add(VideoEditorSeekRequested(playhead)),
      ]);
    });

    testWidgets('moves the playhead into each frame stepped to', (
      tester,
    ) async {
      await pumpSync(tester);
      drawBloc.add(
        VideoEditorDrawFrameSettingsChanged(
          frameByFrame,
          playhead: drawVideoFrameStart(79),
          timeline: timeline(),
        ),
      );
      await tester.pump();

      drawBloc.add(
        VideoEditorDrawFrameStepped(
          forward: true,
          timeline: timeline(),
        ),
      );
      await tester.pump();

      verify(
        () => mainBloc.add(
          VideoEditorSeekRequested(drawFramePlayhead(80, videoDuration)),
        ),
      ).called(1);
    });

    testWidgets('pauses playback before moving to the frame', (tester) async {
      when(
        () => mainBloc.state,
      ).thenReturn(const VideoEditorMainState(isPlaying: true));
      await pumpSync(tester);

      drawBloc.add(
        VideoEditorDrawFrameSettingsChanged(
          frameByFrame,
          playhead: drawVideoFrameStart(79),
          timeline: timeline(),
        ),
      );
      await tester.pump();

      verifyInOrder([
        () => mainBloc.add(
          const VideoEditorExternalPauseRequested(isPaused: true),
        ),
        () => mainBloc.add(
          VideoEditorSeekRequested(drawFramePlayhead(79, videoDuration)),
        ),
      ]);
    });

    testWidgets('does not touch playback that is already paused', (
      tester,
    ) async {
      await pumpSync(tester);

      drawBloc.add(
        VideoEditorDrawFrameSettingsChanged(
          frameByFrame,
          playhead: drawVideoFrameStart(79),
          timeline: timeline(),
        ),
      );
      await tester.pump();

      verifyNever(
        () => mainBloc.add(
          const VideoEditorExternalPauseRequested(isPaused: true),
        ),
      );
    });

    testWidgets('moves the playhead to where the editor shows a frame of '
        'the export inside a dissolve', (tester) async {
      DivineVideoClip clip(String id, {ClipTransition? transition}) =>
          DivineVideoClip(
            id: id,
            video: EditorVideo.file('/documents/$id.mp4'),
            duration: const Duration(seconds: 1),
            recordedAt: DateTime(2026),
            targetAspectRatio: .vertical,
            originalAspectRatio: 9 / 16,
            transition: transition,
          );
      when(() => clipBloc.state).thenReturn(
        ClipEditorState(
          clips: [
            clip(
              'a',
              transition: const ClipTransition(
                type: ClipTransitionType.dissolve,
              ),
            ),
            clip('b'),
          ],
        ),
      );
      await pumpSync(tester);

      drawBloc.add(
        VideoEditorDrawFrameSettingsChanged(
          frameByFrame,
          playhead: const Duration(milliseconds: 1500),
          timeline: timeline(),
        ),
      );
      await tester.pump();

      // The editor's 1.5 s is the export's 1 s, frame 30; the playhead goes
      // to just before frame 31, 33,333 µs on in the export.
      expect(drawBloc.state.frameIndex, 30);
      verify(
        () => mainBloc.add(
          const VideoEditorSeekRequested(
            Duration(seconds: 1, microseconds: 533332),
          ),
        ),
      ).called(1);
    });

    testWidgets('leaves the playhead alone while frame-by-frame drawing is '
        'off', (tester) async {
      await pumpSync(tester);

      drawBloc.add(
        VideoEditorDrawReset(
          playhead: const Duration(seconds: 2),
          timeline: timeline(),
        ),
      );
      await tester.pump();

      verifyNever(() => mainBloc.add(any()));
    });
  });
}
