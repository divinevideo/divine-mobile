import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' as model;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/video_editor/video_editor_merge_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group(VideoEditorMergeService, () {
    setUp(() {
      VideoEditorRenderService.renderVideoOverride = ({
        required clips,
        required usePersistentStorage,
        aspectRatio,
        parameters,
        taskId,
        maxOutputDuration,
      }) async => '/documents/merged.mp4';
    });
    tearDown(() => VideoEditorRenderService.renderVideoOverride = null);

    DivineVideoClip clip(
      String id,
      ClipTransitionType type,
      Duration duration,
    ) => DivineVideoClip(
      id: id,
      video: EditorVideo.file('/documents/$id.mp4'),
      duration: duration,
      recordedAt: DateTime(2026),
      targetAspectRatio: model.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      transition: ClipTransition(
        type: type,
        duration: const Duration(milliseconds: 100),
      ),
    );

    for (final type in [
      ClipTransitionType.flash,
      ClipTransitionType.lightLeak,
      ClipTransitionType.dissolve,
    ]) {
      test(
        'merged $type duration follows the rendered overlaps and loop seam',
        () async {
          final result = await VideoEditorMergeService.mergeClips(
            clips: [
              clip('first', type, const Duration(milliseconds: 250)),
              clip('second', type, const Duration(milliseconds: 250)),
            ],
            renderId: 'merge-duration',
          );
          expect(result!.duration, const Duration(milliseconds: 375));
        },
      );
    }

    test(
      'merged duration is uncapped for an intermediate longer than a post',
      () async {
        final result = await VideoEditorMergeService.mergeClips(
          clips: [
            clip(
              'first',
              ClipTransitionType.dissolve,
              const Duration(seconds: 4),
            ),
            clip(
              'second',
              ClipTransitionType.dissolve,
              const Duration(seconds: 4),
            ),
          ],
          renderId: 'uncapped-merge-duration',
        );
        expect(result!.duration, const Duration(milliseconds: 7800));
      },
    );
  });
}
