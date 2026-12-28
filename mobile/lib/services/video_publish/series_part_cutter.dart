// ABOUTME: Cuts one part of a 60s render into a video of its own, for the
// ABOUTME: series the recording posts as (#8105).

import 'dart:io';

import 'package:models/models.dart' show VideoStickerRegion;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_editor/video_render_watchdog.dart';
import 'package:openvine/services/video_publish/creator_identity_proof.dart';
import 'package:openvine/services/video_publish/series_parts_publish.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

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
  ///
  /// [attachCreatorIdentity] adds the poster's identity to each part's proof,
  /// as a post's proof carries it.
  const SeriesPartCutter({
    required AttachCreatorIdentity attachCreatorIdentity,
    ({String? Function() currentPubkey, C2paCreatorBindingFactory factory})?
    signing,
    RenderSeriesPart render = _renderPart,
    ProveSeriesPart prove = VideoEditorRenderService.reproofRenderedClip,
    Future<Directory> Function() outputDirectory =
        getApplicationDocumentsDirectory,
  }) : _attachCreatorIdentity = attachCreatorIdentity,
       _signing = signing,
       _render = render,
       _prove = prove,
       _outputDirectory = outputDirectory;

  final AttachCreatorIdentity _attachCreatorIdentity;
  final ({String? Function() currentPubkey, C2paCreatorBindingFactory factory})?
  _signing;
  final RenderSeriesPart _render;
  final ProveSeriesPart _prove;
  final Future<Directory> Function() _outputDirectory;

  static Future<void> _renderPart(String outputPath, VideoRenderData task) =>
      VideoEditorRenderService.cancelAndRender(
        outputPath,
        task,
        purpose: .cutSeriesPart,
      );

  /// Cuts [window] out of the render of [series] into a file of its own, as
  /// the video of the part whose draft is [partId].
  ///
  /// The part is proven as an edit of the completed render, preserving its
  /// full composition history and its decision about unattested sources,
  /// and then gains the identity of the account posting it: the binding
  /// covers one file, so the render's cannot stand for its parts (#12201).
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
    final signing = _signing;
    final selection = series.seriesSelection;
    final owner = selection is ExistingVideoSeries ? selection.pubkey : null;
    void checkOwner() {
      if (signing != null &&
          (owner == null || signing.currentPubkey() != owner)) {
        throw const CreatorBindingAccountChangedException();
      }
    }

    checkOwner();
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final directory = (await _outputDirectory()).path;
    // One file per episode of one render. A retry of a part whose event may
    // be out already posts this same file again, so the event keeps its address
    // and replaces the one a relay holds instead of adding a second video.
    final renderPath = rendered.requireVideo.file?.path;
    final cutPath = p.join(
      directory,
      renderPath == null
          ? '${partId}_${stamp}_cut.mp4'
          : seriesPartCacheFilename(partId, renderPath, window),
    );
    final hasCachedCut = File(cutPath).existsSync();
    var createdCut = false;
    final writingPath = p.join(directory, '${partId}_$stamp.mp4');
    final taskId = 'series_part_$stamp';
    var renderSettled = hasCachedCut;
    var handedOff = false;
    final render = hasCachedCut
        ? Future<void>.value()
        : Future<void>.sync(
            () => _render(
              writingPath,
              VideoRenderData(
                id: taskId,
                videoSegments: [VideoSegment(video: rendered.requireVideo)],
                startTime: window.start,
                endTime: window.end,
              ),
            ),
          ).whenComplete(() => renderSettled = true);
    try {
      if (!hasCachedCut) {
        await VideoRenderWatchdog.run(
          render: render,
          taskId: taskId,
          cancelTask: VideoEditorRenderService.cancelTask,
          timeout: VideoEditorConstants.clipTrimWatchdogTimeout,
          reason: 'series part cut failed',
        );
        // Written under a name of its own first, so a cut cut short never
        // passes for a finished one.
        File(writingPath).renameSync(cutPath);
        createdCut = true;
      }
      final clip = rendered.copyWith(
        id: partId,
        video: EditorVideo.file(cutPath),
        duration: window.duration,
        stickerRegions: _regionsInWindow(rendered.stickerRegions, window),
      );
      // A parked upload does not cancel the native render. Check before
      // proving and pin the signer through any awaits inside native proof.
      checkOwner();
      Future<String?> prove() => _prove(
        clip: clip,
        clips: [rendered],
        editorStateHistory: series.editorStateHistory,
      );
      final proven = signing == null
          ? await prove()
          : await NativeProofModeService.withCreatorBindingFactory(
              signing.factory.boundTo(owner!),
              prove,
            );
      checkOwner();
      // After the edit is signed, which rewrites the file the binding hashes.
      final proof = await _attachCreatorIdentity(
        filePath: cutPath,
        proofManifestJson: proven,
      );
      checkOwner();
      handedOff = true;
      return (clip: clip, proofManifestJson: proof);
    } on CreatorBindingAccountChangedException {
      rethrow;
    } on VideoRenderFailedException {
      rethrow;
    } on Exception catch (error) {
      throw VideoRenderFailedException.native(error);
    } finally {
      if (!handedOff) {
        final cleanup = _removeAfterRender(render, [
          writingPath,
          if (createdCut) cutPath,
        ]);
        if (renderSettled) {
          await cleanup;
        } else {
          // The watchdog returns before a stalled native writer releases its
          // file. Keep ownership until it settles, including late success.
          runDetached(
            cleanup,
            'remove a failed series cut after its writer settles',
            logName: 'SeriesPartCutter',
            category: LogCategory.video,
          );
        }
      }
    }
  }

  Future<void> _removeAfterRender(
    Future<void> render,
    List<String> paths,
  ) async {
    try {
      await render;
    } on Object {
      // A failed writer may have left a partial file all the same.
    }
    for (final path in paths) {
      try {
        final output = File(path);
        if (output.existsSync()) output.deleteSync();
      } on FileSystemException catch (error, stackTrace) {
        Log.warning(
          'Could not remove failed series cut $path',
          name: 'SeriesPartCutter',
          category: LogCategory.video,
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }
}

/// The hit regions use the same clock as the pixels cut into this part.
List<VideoStickerRegion> _regionsInWindow(
  List<VideoStickerRegion> regions,
  VideoSeriesPartWindow window,
) => [
  for (final region in regions)
    if ((region.end == null || region.end! > window.start) &&
        (region.start == null || region.start! < window.end))
      VideoStickerRegion(
        kind: region.kind,
        target: region.target,
        centerX: region.centerX,
        centerY: region.centerY,
        width: region.width,
        height: region.height,
        rotation: region.rotation,
        start: region.start == null
            ? null
            : (region.start! < window.start ? window.start : region.start!) -
                  window.start,
        end: region.end == null
            ? null
            : (region.end! > window.end ? window.end : region.end!) -
                  window.start,
        style: region.style,
        label: region.label,
        audience: region.audience,
      ),
];
