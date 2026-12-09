// ABOUTME: Tests how far the live preview of the editor's video effects runs
// ABOUTME: on a timeline longer than the export.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as model show AspectRatio;
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/effects_editor/video_editor_effects_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/widgets/video_editor/effects_editor/video_editor_effects_preview.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show EditorVideo, VideoEffectPreview;

class _MockClipEditorBloc extends MockBloc<ClipEditorEvent, ClipEditorState>
    implements ClipEditorBloc {}

void main() {
  group(VideoEditorEffectsPreview, () {
    testWidgets('runs the effects to the end of the clips, also past where '
        'the export stops', (tester) async {
      const length = Duration(seconds: 10);
      expect(length, greaterThan(VideoEditorConstants.maxDuration));
      final clips = _MockClipEditorBloc();
      when(() => clips.state).thenReturn(
        ClipEditorState(
          clips: [
            DivineVideoClip(
              id: 'clip',
              video: EditorVideo.file('/tmp/clip.mp4'),
              duration: length,
              recordedAt: DateTime(2026),
              targetAspectRatio: model.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<ClipEditorBloc>.value(value: clips),
            BlocProvider(create: (_) => VideoEditorEffectsCubit()),
            BlocProvider(create: (_) => VideoEditorAudioVisualizerCubit()),
          ],
          child: VideoEditorScope(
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
            onAddEditTextLayer: ([layer]) async => null,
            onOpenMusicLibrary: () {},
            onOpenVoiceOver: () {},
            onOpenCaptions: () {},
            onOpenEffects: () {},
            child: const VideoEditorEffectsPreview(child: SizedBox.shrink()),
          ),
        ),
      );

      expect(
        tester
            .widget<VideoEffectPreview>(find.byType(VideoEffectPreview))
            .videoDuration,
        length,
      );
    });
  });
}
