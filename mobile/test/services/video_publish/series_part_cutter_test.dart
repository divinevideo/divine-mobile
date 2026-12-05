import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/services/video_publish/series_part_cutter.dart';
import 'package:path/path.dart' as path;
import 'package:pro_video_editor/pro_video_editor.dart';

DivineVideoClip _clip(String id, String path, Duration duration) =>
    DivineVideoClip(
      id: id,
      video: EditorVideo.file(path),
      duration: duration,
      recordedAt: DateTime(2025),
      originalAspectRatio: 9 / 16,
      targetAspectRatio: .vertical,
    );

DivineVideoDraft _seriesDraft({bool rendered = true}) => DivineVideoDraft(
  id: 'publish_1',
  clips: [_clip('clip_1', '/tmp/clip_1.mp4', const Duration(seconds: 20))],
  title: 'Summit day',
  description: '',
  hashtags: const {},
  selectedApproach: 'camera',
  createdAt: DateTime(2025),
  lastModified: DateTime(2025),
  publishStatus: PublishStatus.publishing,
  publishAttempts: 1,
  editorStateHistory: const {'layers': <Object>[]},
  finalRenderedClip: rendered
      ? _clip('render', '/tmp/render.mp4', const Duration(seconds: 20))
      : null,
  maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
);

const _window = VideoSeriesPartWindow(
  start: Duration(milliseconds: 6300),
  end: Duration(milliseconds: 12600),
);

void main() {
  group(SeriesPartCutter, () {
    late Directory outputDirectory;

    setUp(() async {
      outputDirectory = await Directory.systemTemp.createTemp('series_cut');
    });

    tearDown(() => outputDirectory.delete(recursive: true));

    group('cut', () {
      test(
        'renders the window of the render into a video of its own',
        () async {
          final rendered = <(String, VideoRenderData)>[];
          final proven = <(DivineVideoClip, List<DivineVideoClip>, Object)>[];
          final cutter = SeriesPartCutter(
            render: (outputPath, task) async =>
                rendered.add((outputPath, task)),
            prove:
                ({
                  required clip,
                  required clips,
                  required editorStateHistory,
                }) async {
                  proven.add((clip, clips, editorStateHistory));
                  return '{"videoHash":"part"}';
                },
            outputDirectory: () async => outputDirectory,
          );
          final series = _seriesDraft();

          final part = await cutter.cut(series, _window, 'publish_1_part2');

          final (outputPath, task) = rendered.single;
          expect(path.dirname(outputPath), outputDirectory.path);
          expect(path.basename(outputPath), startsWith('publish_1_part2_'));
          expect(task.startTime, _window.start);
          expect(task.endTime, _window.end);
          expect(
            task.videoSegments?.single.video.file?.path,
            '/tmp/render.mp4',
          );
          expect(part.clip.id, 'publish_1_part2');
          expect(part.clip.video?.file?.path, outputPath);
          expect(part.clip.duration, _window.duration);
          expect(part.proofManifestJson, '{"videoHash":"part"}');
          final (provenClip, sources, history) = proven.single;
          expect(provenClip, same(part.clip));
          expect(sources, same(series.clips));
          expect(history, series.editorStateHistory);
        },
      );

      test('reports a failed render as a render failure', () async {
        final cutter = SeriesPartCutter(
          render: (_, _) async => throw PlatformException(code: 'RENDER'),
          prove: ({
            required clip,
            required clips,
            required editorStateHistory,
          }) async => fail('proved a failed cut'),
          outputDirectory: () async => outputDirectory,
        );

        await expectLater(
          cutter.cut(_seriesDraft(), _window, 'publish_1_part2'),
          throwsA(
            isA<VideoRenderFailedException>().having(
              (error) => error.reason,
              'reason',
              VideoRenderFailureReason.nativeRender,
            ),
          ),
        );
      });

      test('refuses a series draft that has no render', () async {
        final cutter = SeriesPartCutter(
          render: (_, _) async => fail('cut without a render'),
          outputDirectory: () async => outputDirectory,
        );

        await expectLater(
          cutter.cut(_seriesDraft(rendered: false), _window, 'publish_1_part2'),
          throwsStateError,
        );
      });
    });
  });
}
