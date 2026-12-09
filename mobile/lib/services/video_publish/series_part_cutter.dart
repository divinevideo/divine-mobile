// ABOUTME: Cuts one part of a 60s render into a video of its own, for the
// ABOUTME: series the recording posts as (#8105).

import 'dart:io';

import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:openvine/services/video_publish/series_parts_publish.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

/// Renders [task] into the file at [outputPath].
typedef RenderSeriesPart = Future<void> Function(
  String outputPath,
  VideoRenderData task,
);

/// Proves [clip], a video edited from [clips], or returns null when it
/// cannot be proven.
typedef ProveSeriesPart = Future<String?> Function({
  required DivineVideoClip clip,
  required List<DivineVideoClip> clips,
  required Map<String, dynamic> editorStateHistory,
});

/// Cuts the parts of a 60s render into videos of their own (#8105).
class SeriesPartCutter {
  /// Creates a cutter. The defaults render and prove on the device.
  const SeriesPartCutter({
    RenderSeriesPart render = VideoEditorRenderService.cancelAndRender,
    ProveSeriesPart prove = VideoEditorRenderService.reproofRenderedClip,
    Future<Directory> Function() outputDirectory =
        getApplicationDocumentsDirectory,
  }) : _render = render,
       _prove = prove,
       _outputDirectory = outputDirectory;

  final RenderSeriesPart _render;
  final ProveSeriesPart _prove;
  final Future<Directory> Function() _outputDirectory;

  /// Cuts [window] out of the render of [series] into a file of its own, as
  /// the video of the part whose draft is [partId].
  ///
  /// The part is proven as an edit of the completed render, preserving its
  /// full composition history and its decision about unattested sources.
  ///
  /// Throws a [VideoRenderFailedException] when the cut fails, and a
  /// [StateError] when [series] has no render.
  Future<SeriesPartVideo> cut(
    DivineVideoDraft series,
    VideoSeriesPartWindow window,
    String partId,
  ) async {
    final rendered = series.finalRenderedClip;
    if (rendered == null) {
      throw StateError('Series draft ${series.id} has no render');
    }
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final outputPath = p.join(
      (await _outputDirectory()).path,
      '${partId}_$stamp.mp4',
    );
    final taskId = 'series_part_$stamp';
    try {
      await VideoRenderWatchdog.run(
        render: _render(
          outputPath,
          VideoRenderData(
            id: taskId,
            videoSegments: [VideoSegment(video: rendered.requireVideo)],
            startTime: window.start,
            endTime: window.end,
          ),
        ),
        taskId: taskId,
        cancelTask: VideoEditorRenderService.cancelTask,
        timeout: VideoEditorConstants.clipTrimWatchdogTimeout,
        reason: 'series part cut failed',
      );
    } on VideoRenderFailedException {
      rethrow;
    } on Exception catch (error) {
      throw VideoRenderFailedException.native(error);
    }

    final clip = rendered.copyWith(
      id: partId,
      video: EditorVideo.file(outputPath),
      duration: window.duration,
    );
    final proof = await _prove(
      clip: clip,
      clips: [rendered],
      editorStateHistory: series.editorStateHistory,
    );
    return (clip: clip, proofManifestJson: proof);
  }
}
