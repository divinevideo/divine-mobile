// ABOUTME: Posts a 60s recording as its series: one video per part, cut from
// ABOUTME: the whole render and published in order (#8105).

import 'dart:io';

import 'package:flutter/widgets.dart' show SizedBox;
import 'package:models/models.dart' show AudioEvent, InspiredByInfo;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/extensions/draft_audio_tracks_extensions.dart';
import 'package:openvine/extensions/draft_edit_meta_extensions.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/audio_render_window.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/services/c2pa_creator_binding_factory.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/video_editor/video_editor_audio_render.dart';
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
/// series, and completes with whether nothing is left to add: the series
/// holds it now, or the series is gone for good and the next parts go out
/// without it. Repeating it does not add the part twice.
typedef AddSeriesEpisode = Future<bool> Function(
  DivineVideoDraft series,
  String episode,
);

/// Stable local filename for the episode whose draft is [partId], cut at
/// [window] out of an unchanged render.
///
/// The episode is part of the name because a duplicated draft shares the
/// render: posting the copy must not reuse, re-sign or delete the cut that a
/// retry of the original still has to post.
String seriesPartCacheFilename(
  String partId,
  String renderPath,
  VideoSeriesPartWindow window,
) =>
    '${partId}_${p.basenameWithoutExtension(renderPath)}_'
    '${window.start.inMilliseconds}-${window.end.inMilliseconds}.mp4';

/// Whether [draft] publishes one part of a series rather than a post of its
/// own. Such a draft is deleted once the series' draft records that its part is
/// out. A saved one whose publish failed or was parked stays for the retry.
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
  // Timeline tracks replace the recorder sound in buildRenderAudioTracks.
  // The render uses composition times directly, including a whole-video
  // fallback for an absent or invalid window.
  final tracks = series.editorAudioTracks;
  final audible = tracks.where((track) {
    final (:startTime, :endTime) = renderWindowOf(track);
    return track.volume > 0 &&
        hasRenderAudioSource(track) &&
        (startTime == null || startTime < window.end) &&
        (endTime == null || endTime > window.start) &&
        _sourceStillPlaying(track, startTime ?? Duration.zero, window.start);
  }).toList();
  final selected = series.playedSelectedSound;
  final sound = _episodeSound(selected, tracks, audible, window);
  // The credit form edits the recorder selection or the first timeline
  // track. A local import's license must not transfer to the camera mix.
  final creditSource = selected ?? tracks.firstOrNull;
  final mix = tracks.isEmpty ? [?sound] : audible;
  final keepCredit =
      creditSource == null ||
      mix.any((track) => _sameSound(track, creditSource));
  // One reused sound can hide the credit form for the entire recording.
  // Never offer an episode's mix under someone else's import credit or
  // silently publish an uncredited import as the poster's own sound.
  final uncreditedImport = mix.any(
    (track) =>
        track.isLocalImport &&
        (creditSource == null ||
            !creditSource.isLocalImport ||
            !_sameSound(track, creditSource) ||
            series.audioShareAttribution?.isValid != true),
  );
  final meta = captions == null && tracks.isEmpty
      ? null
      : {
          ...series.editMeta,
          if (captions != null)
            VideoEditorConstants.captionsStateHistoryKey: captions.toJson(),
          if (tracks.isNotEmpty)
            VideoEditorConstants.audioStateHistoryKey: [
              for (final track in audible) track.toJson(),
            ],
        };
  final credits = DivineVideoClip.combinedSourceCredits(
    clipsShownInExport(
      series.clips,
      maxOutputDuration:
          series.maxOutputDuration ?? VideoEditorConstants.seriesMaxDuration,
      start: window.start,
      end: window.end,
    ),
  );
  final sources = credits.where((credit) => credit.hasAddressableSource);
  return series.copyWith(
    clipSourceCredits: credits,
    selectedSound: sound,
    allowAudioReuse: series.allowAudioReuse && !uncreditedImport,
    audioShareAttribution: keepCredit && !uncreditedImport
        ? series.audioShareAttribution
        : null,
    clearSelectedSound: sound == null,
    inspiredByVideo:
        series.inspiredByVideo ??
        (sound?.sourceVideoReference != null
            ? InspiredByInfo(
                addressableId: sound!.sourceVideoReference!,
                relayUrl: sound.sourceVideoRelay,
              )
            : sources.length == 1
            ? sources.single.inspiredByInfo
            : null),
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

// A non-looping sound can run out before its composition window ends.
// Measure the source clock at the cut, including any speed ramp.
bool _sourceStillPlaying(AudioEvent sound, Duration start, Duration cut) {
  final seconds = sound.duration;
  if (seconds == null || seconds <= 0) return true;
  final elapsed = cut > start ? cut - start : Duration.zero;
  return sound.startOffset + sound.sourceOffsetAt(elapsed) <
      Duration(milliseconds: (seconds * 1000).round());
}

bool _sameSound(AudioEvent track, AudioEvent selected) =>
    track.id == selected.id ||
    (selected.isLocalImport &&
        track.isLocalImport &&
        // Effects replace both the timeline ID and the rendered file.
        selected.originalLocalFilePath != null &&
        track.originalLocalFilePath == selected.originalLocalFilePath) ||
    (selected.attributionEventId != null &&
        track.attributionEventId == selected.attributionEventId);

AudioEvent? _episodeSound(
  AudioEvent? selected,
  List<AudioEvent> tracks,
  List<AudioEvent> audible,
  VideoSeriesPartWindow window,
) {
  if (tracks.isEmpty) {
    if (selected == null ||
        selected.volume <= 0 ||
        !hasRenderAudioSource(selected)) {
      return null;
    }
    final duration = selected.duration;
    if (duration == null ||
        duration <= 0 ||
        Duration(milliseconds: (duration * 1000).toInt()) <= window.start ||
        !_sourceStillPlaying(selected, Duration.zero, window.start)) {
      return null;
    }
    return selected;
  }
  // Keep a recorder choice if it actually plays in this cut. A timeline
  // instance can have a unique suffix on the same underlying sound ID.
  if (selected != null &&
      hasRenderAudioSource(selected) &&
      audible.any((track) => _sameSound(track, selected))) {
    return selected;
  }
  return audible
      .where(
        (track) =>
            !track.isClipAnchoredOriginalSound &&
            track.attributionEventId != null,
      )
      .firstOrNull;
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
/// A part counts once its series holds it, or once the series is gone for
/// good. A part that went out but is not in a series that may still take it
/// stops the series too: the draft keeps its address in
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

  /// Checks the destination before rendering or resuming any episode.
  static PublishError? validateTarget(
    DivineVideoDraft draft, {
    required bool isEpisode,
  }) {
    // Background retries bypass the form. Reject disabled series and
    // single-video targets before any part can go out.
    if (draft.challengeContext != null ||
        draft.videoReplyContext != null ||
        !isEpisode) {
      Log.warning(
        'Series publishing is unavailable for draft ${draft.id}',
        category: LogCategory.video,
      );
      return const PublishError(PublishErrorKind.generic);
    }
    // Its episodes go out one after the other right away. Scheduling the
    // first would settle the whole draft and lose the rest.
    if (draft.scheduledAt != null) {
      return const PublishError(PublishErrorKind.scheduleRejected);
    }
    return null;
  }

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

  /// A replacement render gets a new filename. First reconcile any
  /// unconfirmed cut against the original name and window. A result ends
  /// the attempt, otherwise render from the latest durable checkpoint, and
  /// add the episode that went out to the result with
  /// [PublishResult.afterEpisodes].
  Future<
    ({
      PublishResult? result,
      DivineVideoDraft? advanced,
      PublishSuccess? episode,
    })
  >
  resumeBeforeRender(
    DivineVideoDraft saved,
    Future<PublishResult> Function(DivineVideoDraft part) publishPart, {
    required bool Function() sameOwner,
    SeriesPublishControl? control,
  }) async {
    const nothing = (result: null, advanced: null, episode: null);
    ({
      PublishResult? result,
      DivineVideoDraft? advanced,
      PublishSuccess? episode,
    })
    ended(PublishResult result) =>
        (result: result, advanced: null, episode: null);
    final rendered = saved.finalRenderedClip;
    if (rendered == null) return nothing;
    // Once all episodes are public, only a final append or cleanup can
    // remain. Use the normal checkpoint and timeline checks for both. That
    // needs no render, so an older one still counts unless it left footage
    // out, which a new render can post.
    final plan = saved.remainingSeriesPlan;
    if (plan.firstIndex > 0 &&
        plan.windows.isEmpty &&
        !(saved.hasStaleFinalRender &&
            plan.missesFootage(_timelinePlan(saved), rendered.duration))) {
      if (!sameOwner()) return ended(const PublishError(.accountChanged));
      return ended(await _publish(saved, publishPart, control: control));
    }
    if (saved.seriesEpisodeNotAdded != null) return nothing;
    final pending = await _drafts.getDraftById(
      seriesPartDraftId(saved.id, saved.seriesPartsPublished),
    );
    if (pending == null) return nothing;
    if (!sameOwner()) return ended(const PublishError(.accountChanged));
    final resumed = await _publish(
      saved,
      publishPart,
      control: control,
      retryCut: pending,
    );
    if (resumed is! PublishSuccess) return ended(resumed);
    final advanced = await _drafts.getDraftById(saved.id);
    if (advanced == null ||
        advanced.seriesPartsPublished <= saved.seriesPartsPublished) {
      return ended(const PublishError(.interrupted).afterEpisodes(resumed));
    }
    if (advanced.remainingSeriesPlan.windows.isEmpty) return ended(resumed);
    return (result: null, advanced: advanced, episode: resumed);
  }

  /// What the edited timeline of [series] still has to post, whatever its
  /// render holds.
  static VideoSeriesPartPlan _timelinePlan(DivineVideoDraft series) => series
      .copyWith(clearFinalRenderedClip: true, skipUpdateLastModified: true)
      .remainingSeriesPlan;

  /// Publishes, through [publishPart], every part of [series] that is not
  /// out yet.
  ///
  /// Returns the first failure, or the success of the first part published
  /// now, so the confirmation leads to the start of what just went out.
  Future<PublishResult> publish(
    DivineVideoDraft series,
    Future<PublishResult> Function(DivineVideoDraft part) publishPart, {
    SeriesPublishControl? control,
  }) => _publish(series, publishPart, control: control);

  Future<PublishResult> _publish(
    DivineVideoDraft series,
    Future<PublishResult> Function(DivineVideoDraft part) publishPart, {
    SeriesPublishControl? control,
    DivineVideoDraft? retryCut,
  }) async {
    const stopped = PublishError(PublishErrorKind.accountChanged);
    bool parked() => control?.isSeriesParked(series.id) ?? false;
    Future<void> save(DivineVideoDraft draft) =>
        control?.saveSeriesProgress(draft) ?? _drafts.saveDraft(draft);

    final cut = _cut;
    final rendered = series.finalRenderedClip;
    // An older render still names the cut a retry has to post again: that
    // episode may be public already, and a new cut would post it twice.
    if (cut == null || rendered == null) {
      return _needsRender(series);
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
    var plan = progressed.remainingSeriesPlan;
    if (retryCut == null &&
        series.hasStaleFinalRender &&
        plan.windows.isNotEmpty) {
      return _needsRender(series);
    }
    // The parent file is gone. Only the exact saved attempt can run until
    // the owner has rebuilt the full render for subsequent episodes.
    if (retryCut != null &&
        (progressed.seriesEpisodeNotAdded != null ||
            plan.windows.isEmpty ||
            retryCut.sourceDraftId != series.id ||
            retryCut.id != seriesPartDraftId(series.id, plan.firstIndex))) {
      return const PublishError(.interrupted);
    }
    final attempted = plan.windows.isEmpty
        ? null
        : retryCut ??
              await _drafts.getDraftById(
                seriesPartDraftId(series.id, plan.firstIndex),
              );
    if (parked()) return stopped;
    if (attempted != null) plan = _planFrom(progressed, plan, attempted);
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
    final timeline = _timelinePlan(progressed);
    if (plan.missesFootage(timeline, rendered.duration)) {
      return const PublishError(PublishErrorKind.generic);
    }
    if (plan.windows.isEmpty) {
      return progressed.seriesPartsPublished > 0
          ? const PublishSuccess()
          : const PublishError(PublishErrorKind.generic);
    }

    // Never cut a sliver left by a trim or reorder. Borrowing from a
    // neighbour would post frames again.
    if (plan.hasSliver(timeline)) {
      return const PublishError(PublishErrorKind.generic);
    }
    PublishSuccess? posted;
    for (final (index, window) in plan.indexed) {
      final result = await _publishPart(
        progressed,
        index: index,
        window: window,
        count: plan.count,
        attempted: index == plan.firstIndex ? attempted : null,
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
      if (result is! PublishSuccess) return result.afterEpisodes(posted);
      posted = result.afterEpisodes(posted) as PublishSuccess;
      if (result.seriesEpisodeNotAdded != null) {
        return const PublishError(PublishErrorKind.seriesEpisodeNotAdded)
            .afterEpisodes(posted);
      }
      if (parked()) return stopped.afterEpisodes(posted);
      if (retryCut != null) break;
    }
    return posted ?? const PublishSuccess();
  }

  PublishError _needsRender(DivineVideoDraft series) {
    // The publish flow renders a series before it hands it over; there is
    // nothing to cut the parts from without that render.
    Log.error(
      'Series draft ${series.id} has no render to cut its parts from',
      category: LogCategory.video,
    );
    return const PublishError(PublishErrorKind.generic);
  }

  /// [plan] with the episode saved in [attempted] where it was cut.
  ///
  /// That episode can be public already. An update can plan other windows for
  /// the same render, and a moved cut does too, but only this one posts it
  /// again at its address. What follows is planned from where it ends.
  VideoSeriesPartPlan _planFrom(
    DivineVideoDraft series,
    VideoSeriesPartPlan plan,
    DivineVideoDraft attempted,
  ) {
    final length = attempted.finalRenderedClip?.duration;
    final rendered = series.finalRenderedClip?.duration;
    if (length == null || rendered == null) return plan;
    final start = plan.windows.first.start;
    final window = VideoSeriesPartWindow(start: start, end: start + length);
    if (window == plan.windows.first ||
        length <= Duration.zero ||
        length > VideoEditorConstants.maxDuration ||
        window.end > rendered ||
        _savedCut(series, window, attempted) == null) {
      return plan;
    }
    final rest = series
        .copyWith(
          seriesPartsPublished: plan.firstIndex + 1,
          clearSeriesEpisodeNotAdded: true,
          seriesPublishedUntil: window.end,
          skipUpdateLastModified: true,
        )
        .remainingSeriesPlan;
    return VideoSeriesPartPlan(
      firstIndex: plan.firstIndex,
      windows: [window, ...rest.windows],
    );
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
    required DivineVideoDraft? attempted,
    required CutSeriesPart cut,
    required Future<PublishResult> Function(DivineVideoDraft part) publishPart,
    required Future<bool> Function(PublishSuccess result) checkpoint,
  }) async {
    final partId = seriesPartDraftId(series.id, index);
    DivineVideoClip? partClip;
    var published = false;
    var mayReclaim = false;
    try {
      final saved = attempted ?? await _drafts.getDraftById(partId);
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
    } on CreatorBindingAccountChangedException {
      return const PublishError(.accountChanged);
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
        p.basename(path) !=
            seriesPartCacheFilename(saved.id, renderPath, window) ||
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
