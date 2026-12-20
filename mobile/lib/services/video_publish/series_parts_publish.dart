// ABOUTME: Posts a 60s recording as its series: one video per part, cut from
// ABOUTME: the whole render and published in order (#8105).

import 'dart:io';

import 'package:flutter/widgets.dart' show SizedBox;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/draft_edit_meta_extensions.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/services/video_publish/draft_caption_track.dart';
import 'package:openvine/services/video_publish/draft_publish_metadata_guard.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:path/path.dart' as p;
import 'package:pro_image_editor/pro_image_editor.dart'
    show ImportEditorConfigs, ImportStateHistory, Layer;
import 'package:unified_logger/unified_logger.dart';

/// One part of a series as a video of its own: the cut file, and the proof
/// that it was edited from the recording, or null when it carries none.
typedef SeriesPartVideo = ({DivineVideoClip clip, String? proofManifestJson});

/// Cuts [window] out of the render of [series] into the video of the part
/// whose draft is [partId].
typedef CutSeriesPart = Future<SeriesPartVideo> Function(
  DivineVideoDraft series,
  VideoSeriesPartWindow window,
  String partId,
);

/// Adds [episode], a part of [series] published before, to the end of the
/// series, and completes with whether the series holds it now. Repeating it
/// does not add the part twice.
typedef AddSeriesEpisode = Future<bool> Function(
  DivineVideoDraft series,
  String episode,
);

/// Stable local filename for an unchanged render and episode window.
String seriesPartCacheFilename(
  String renderPath,
  VideoSeriesPartWindow window,
) =>
    '${p.basenameWithoutExtension(renderPath)}_part_'
    '${window.start.inMilliseconds}-${window.end.inMilliseconds}.mp4';

/// Whether [draft] publishes one part of a series rather than a post of its
/// own. Such a draft lives only while its part publishes.
bool isSeriesPartDraft(DivineVideoDraft draft) =>
    isSeriesPartDraftId(draft.id, draft.sourceDraftId);

/// The draft that publishes part [index] of [series]: its [video], cut out
/// at [window], with that part's title, caption and cover.
///
/// The first part is the post itself. A later part posts with its own title
/// and caption, left empty where the user wrote none, and its cover is a
/// frame of its own video.
DivineVideoDraft seriesPartDraft(
  DivineVideoDraft series, {
  required int index,
  required VideoSeriesPartWindow window,
  required SeriesPartVideo video,
}) {
  final details = index == 0 ? null : series.seriesParts[index];
  final cover = index == 0
      ? series.thumbnailTimestamp
      : details?.coverTimestamp;
  final captions = draftCaptionTrack(series)
      ?.inWindow(window.start, window.end);
  final meta = captions == null
      ? null
      : {
          ...series.editMeta,
          VideoEditorConstants.captionsStateHistoryKey: captions.toJson(),
        };
  return series.copyWith(
    editorStateHistory: _episodeHistory(series, window, meta),
    editorEditingParameters: meta == null
        ? null
        : {
            ...series.editorEditingParameters,
            'meta': meta,
          },
    id: seriesPartDraftId(series.id, index),
    title: index == 0 ? series.title : details?.title ?? '',
    description: index == 0 ? series.description : details?.description ?? '',
    captionMentions: index == 0 ? series.captionMentions : const [],
    finalRenderedClip: video.clip,
    proofManifestJson: video.proofManifestJson,
    clearProofManifestJson: video.proofManifestJson == null,
    thumbnailTimestamp:
        window.clamp(cover ?? window.defaultCoverTimestamp) - window.start,
    clearCustomThumbnailPath: index > 0,
    clearMaxOutputDuration: true,
    seriesParts: const {},
    seriesCuts: const [],
    seriesPartsPublished: 0,
    clearSeriesEpisodeNotAdded: true,
    sourceDraftId: series.id,
    skipUpdateLastModified: true,
  );
}

/// Keep only the active overlays that contribute to the episode's metadata.
Map<String, dynamic> _episodeHistory(
  DivineVideoDraft series,
  VideoSeriesPartWindow window,
  Map<String, dynamic>? meta,
) {
  final history = series.editorStateHistory;
  if (activeEditorHistoryMeta(history) == null) return history;
  final entries = history['history'] as List;
  final index = (history['position'] as num).toInt();
  final current = entries[index] as Map;
  final layers = current['layers'];
  final activeLayers =
      layers is List &&
          layers.isNotEmpty &&
          layers.every((layer) => layer is Map)
      ? ImportStateHistory.fromMap(
          history,
          configs: ImportEditorConfigs(
            widgetLoader: (id, {meta}) => const SizedBox(),
          ),
        ).stateHistory[index].layers
      : const <Layer>[];
  final timeline = TransitionTimelineMap.fromClips(
    series.clips,
    maxOutputDuration:
        series.maxOutputDuration ?? VideoEditorConstants.maxDuration,
    logClamps: false,
  );

  bool inWindow(Layer layer) {
    final start = timeline.editorToOutputOrNull(layer.startTime);
    final end = timeline.editorToOutputOrNull(layer.endTime);
    return (start == null || end == null || start < end) &&
        (start == null || start < window.end) &&
        (end == null || end > window.start);
  }

  return {
    ...history,
    'history': [
      for (final (step, entry) in entries.indexed)
        if (step == index)
          {
            ...current,
            'meta': ?meta,
            if (layers is List && layers.length == activeLayers.length)
              'layers': [
                for (final (i, layer) in layers.indexed)
                  if (inWindow(activeLayers[i])) layer,
              ],
          }
        else
          entry,
    ],
  };
}

/// Coordinates episode checkpoints with a background upload's account switch.
abstract interface class SeriesPublishControl {
  /// Whether the upload has been parked and must start no further work.
  bool isSeriesParked(String draftId);

  /// Saves progress to the row that currently owns the retry.
  Future<void> saveSeriesProgress(DivineVideoDraft draft);
}

/// Publishes a draft that [DivineVideoDraft.postsAsSeries] as its series.
///
/// Each part is cut from the draft's render and published like any video,
/// one after the other, so the parts join the series in order. A failed
/// part stops the series: the parts before it stay out, the draft counts
/// them in [DivineVideoDraft.seriesPartsPublished], and a retry goes on with
/// the part that failed.
///
/// A part counts once its series holds it. A part that went out but is not
/// in the series stops the series too: the draft keeps its address in
/// [DivineVideoDraft.seriesEpisodeNotAdded], and a retry adds it to the series
/// instead of posting it again.
class SeriesPartsPublish {
  /// Creates the publish. Without [cut] a series cannot be split and fails;
  /// without [addEpisode] a part that is out but not in its series cannot be
  /// added again.
  SeriesPartsPublish({
    required DraftStorageService drafts,
    required void Function({required String draftId, required double progress})
    onProgress,
    CutSeriesPart? cut,
    AddSeriesEpisode? addEpisode,
  }) : _drafts = drafts,
       _onProgress = onProgress,
       _cut = cut,
       _addEpisode = addEpisode;

  final DraftStorageService _drafts;
  final void Function({required String draftId, required double progress})
  _onProgress;
  final CutSeriesPart? _cut;
  final AddSeriesEpisode? _addEpisode;

  /// The part publishing now, whose progress is its share of the series' bar.
  ({String partId, String seriesId, int index, int count})? _active;

  /// Where [progress] of the draft [draftId] shows: a part's progress is its
  /// share of its series' bar, and any other draft reports its own.
  ({String draftId, double progress}) progressOf(
    String draftId,
    double progress,
  ) {
    final active = _active;
    if (active == null || active.partId != draftId) {
      return (draftId: draftId, progress: progress);
    }
    return (
      draftId: active.seriesId,
      progress: (active.index + progress.clamp(0.0, 1.0)) / active.count,
    );
  }

  /// Reports [progress] of the draft [draftId], where [progressOf] shows it.
  void report({required String draftId, required double progress}) {
    final shown = progressOf(draftId, progress);
    _onProgress(draftId: shown.draftId, progress: shown.progress);
  }

  /// Publishes, through [publishPart], every part of [series] that is not
  /// out yet.
  ///
  /// Returns the first failure, or the success of the first part published
  /// now, so the confirmation leads to the start of what just went out.
  Future<PublishResult> publish(
    DivineVideoDraft series,
    Future<PublishResult> Function(DivineVideoDraft part) publishPart, {
    SeriesPublishControl? control,
  }) async {
    const stopped = PublishError(PublishErrorKind.accountChanged);
    bool parked() => control?.isSeriesParked(series.id) ?? false;
    Future<void> save(DivineVideoDraft draft) =>
        control?.saveSeriesProgress(draft) ?? _drafts.saveDraft(draft);

    final cut = _cut;
    final rendered = series.finalRenderedClip;
    if (cut == null || rendered == null || series.hasStaleFinalRender) {
      // The publish flow renders a series before it hands it over; there is
      // nothing to cut the parts from without that render.
      Log.error(
        'Series draft ${series.id} has no render to cut its parts from',
        category: LogCategory.video,
      );
      return const PublishError(PublishErrorKind.generic);
    }
    if (await _drafts.isDraftOwnedByAnotherAccount(series.id)) {
      return const PublishError(PublishErrorKind.accountChanged);
    }

    // A retry hands back the draft as it was first published; how far the
    // series got is only on the saved one.
    final saved = await _drafts.getDraftById(series.id);
    if (parked()) return stopped;
    var progressed = series.copyWith(
      seriesPartsPublished: saved?.seriesPartsPublished,
      seriesEpisodeNotAdded: saved?.seriesEpisodeNotAdded,
      clearSeriesEpisodeNotAdded:
          saved != null && saved.seriesEpisodeNotAdded == null,
      seriesCheckpoint: saved?.seriesProgress,
      seriesPublishedUntil: saved?.seriesPublishedUntilFor(series.clips),
      skipUpdateLastModified: true,
    );
    // Validate after loading the durable checkpoint, but before appending,
    // cutting or uploading anything. A later failure cannot undo a post.
    final plan = progressed.remainingSeriesPlan;
    if (plan.windows.isNotEmpty &&
        resolveDraftPublishMetadata(progressed).exceedsLimit) {
      return const PublishError(PublishErrorKind.metadataLimitReached);
    }
    final pending = progressed.seriesEpisodeNotAdded;
    if (pending case final episode?) {
      // The part is out already: add it to the series, without posting it
      // a second time.
      if (!await _addAgain(progressed, episode)) {
        return const PublishError(PublishErrorKind.seriesEpisodeNotAdded);
      }
      progressed = progressed.copyWith(
        seriesPartsPublished: progressed.seriesPartsPublished + 1,
        clearSeriesEpisodeNotAdded: true,
        skipUpdateLastModified: true,
      );
      await save(progressed);
      if (parked()) return stopped;
    }
    // Adding an already public episode settles membership only. Compare
    // the render with the edited timeline before declaring the draft done.
    final timeline = progressed
        .copyWith(
          clearFinalRenderedClip: true,
          skipUpdateLastModified: true,
        )
        .remainingSeriesPlan;
    if (plan.windows.isEmpty) {
      // An encoded render may end one frame before the edited timeline.
      // Only forgive rounding beyond the render, never an unpublished gap.
      final hasUnpublishedFootage = timeline.windows.any(
        (part) =>
            part.start < rendered.duration ||
            part.end - rendered.duration >
                VideoEditorConstants.keyframeTolerance,
      );
      return progressed.seriesPartsPublished > 0 && !hasUnpublishedFootage
          ? const PublishSuccess()
          : const PublishError(PublishErrorKind.generic);
    }

    // Never cut a sliver left by a trim or reorder. Borrowing from a
    // neighbour would post frames again. A partial render can also contain
    // valid cuts but end before the last unpublished footage. Allow one
    // frame of rounding between the timeline and the encoded file.
    final lastUnposted = timeline.windows.lastOrNull?.end;
    if (plan.windows.any(
          (part) => part.duration < VideoEditorConstants.seriesMinPartDuration,
        ) ||
        (lastUnposted != null &&
            lastUnposted - rendered.duration >
                VideoEditorConstants.keyframeTolerance)) {
      return const PublishError(PublishErrorKind.generic);
    }
    PublishSuccess? first;
    for (final (index, window) in plan.indexed) {
      final result = await _publishPart(
        progressed,
        index: index,
        window: window,
        count: plan.count,
        cut: cut,
        publishPart: (part) async => parked() ? stopped : publishPart(part),
        checkpoint: (result) async {
          final episode = result.seriesEpisodeNotAdded;
          progressed = progressed.copyWith(
            seriesPartsPublished: episode == null ? index + 1 : null,
            seriesEpisodeNotAdded: episode,
            clearSeriesEpisodeNotAdded: episode == null,
            seriesPublishedUntil: window.end,
            skipUpdateLastModified: true,
          );
          await save(progressed);
          return !parked();
        },
      );
      if (result is! PublishSuccess) return result;
      final previous = first;
      first = previous == null
          ? result
          : PublishSuccess(
              stableId: previous.stableId,
              eventId: previous.eventId,
              signedEventBody: previous.signedEventBody,
              inviteWarnings: [
                ...previous.inviteWarnings,
                ...result.inviteWarnings,
              ],
              audioReuseDegraded:
                  previous.audioReuseDegraded || result.audioReuseDegraded,
              collabRoomNotificationPending:
                  previous.collabRoomNotificationPending,
              seriesEpisodeNotAdded: previous.seriesEpisodeNotAdded,
            );
      if (result.seriesEpisodeNotAdded != null) {
        return const PublishError(PublishErrorKind.seriesEpisodeNotAdded);
      }
      if (parked()) return stopped;
    }
    return first ?? const PublishSuccess();
  }

  Future<bool> _addAgain(DivineVideoDraft series, String episode) async {
    final added = await _addEpisode?.call(series, episode) ?? false;
    if (!added) {
      Log.warning(
        'Part ${series.seriesPartsPublished + 1} of series ${series.id} is '
        'out but not in its series',
        category: LogCategory.video,
      );
    }
    return added;
  }

  Future<PublishResult> _publishPart(
    DivineVideoDraft series, {
    required int index,
    required VideoSeriesPartWindow window,
    required int count,
    required CutSeriesPart cut,
    required Future<PublishResult> Function(DivineVideoDraft part) publishPart,
    required Future<bool> Function(PublishSuccess result) checkpoint,
  }) async {
    final partId = seriesPartDraftId(series.id, index);
    DivineVideoClip? partClip;
    var published = false;
    var mayReclaim = false;
    try {
      final saved = await _drafts.getDraftById(partId);
      final video = saved == null
          ? await cut(series, window, partId)
          : _savedCut(series, window, saved);
      // The saved episode can already be public. A changed cut must never
      // overwrite that attempt with a different video address.
      if (video == null) return const PublishError(.interrupted);
      partClip = video.clip;
      _active = (
        partId: partId,
        seriesId: series.id,
        index: index,
        count: count,
      );
      final result = await publishPart(
        seriesPartDraft(series, index: index, window: window, video: video),
      );
      if (result is PublishSuccess) {
        published = true;
        mayReclaim = await checkpoint(result);
      }
      return result;
    } on VideoRenderFailedException catch (error, stackTrace) {
      Log.error(
        'Cutting part ${index + 1} of series ${series.id} failed',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return PublishError(
        error.reason == VideoRenderFailureReason.insufficientStorage
            ? PublishErrorKind.lowStorage
            : PublishErrorKind.generic,
      );
    } finally {
      _active = null;
      // A saved part can have reached a relay even if its reply was lost.
      // Reclaim an acknowledged cut only after saving its parent checkpoint.
      try {
        if (mayReclaim || (!published && !await _drafts.draftExists(partId))) {
          await _drafts.deleteDraft(partId);
          await _deleteCutFile(partClip);
        }
      } on Exception catch (error, stackTrace) {
        Log.warning(
          'Could not reclaim a series episode draft',
          name: 'SeriesPartsPublish',
          category: LogCategory.video,
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
  }

  SeriesPartVideo? _savedCut(
    DivineVideoDraft series,
    VideoSeriesPartWindow window,
    DivineVideoDraft saved,
  ) {
    final renderPath = series.finalRenderedClip?.video?.file?.path;
    if (renderPath == null) return null;
    final clip = saved.finalRenderedClip;
    final path = clip?.video?.file?.path;
    if (clip == null ||
        path == null ||
        p.basename(path) != seriesPartCacheFilename(renderPath, window) ||
        clip.duration != window.duration ||
        !File(path).existsSync()) {
      return null;
    }
    // Re-proving a cached clip can change bytes a relay already accepted.
    return (clip: clip, proofManifestJson: saved.proofManifestJson);
  }

  /// Deletes the file cut for a part that never got a row of its own, such
  /// as one whose publish was refused before it saved anything.
  Future<void> _deleteCutFile(DivineVideoClip? clip) async {
    final path = clip?.video?.file?.path;
    if (path == null) return;
    try {
      final file = File(path);
      if (file.existsSync()) await file.delete();
    } on FileSystemException catch (error) {
      Log.warning(
        'Could not delete the cut series part $path: $error',
        category: LogCategory.video,
      );
    }
  }
}
