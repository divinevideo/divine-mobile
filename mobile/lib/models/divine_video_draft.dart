// ABOUTME: Data model for Vine drafts that users save before publishing
// ABOUTME: Includes video file path, metadata, publish status, and timestamps

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:models/models.dart'
    show
        AspectRatio,
        AudioEvent,
        ClipSourceCredit,
        InspiredByInfo,
        NativeProofData;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/models/challenge_recording_context.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/series_video_edit.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/ideas_transcript.dart';
import 'package:openvine/models/video_editor/series_checkpoint.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/utils/draft_audio_path_resolver.dart';
import 'package:openvine/utils/editor_state_history_compaction.dart';
import 'package:openvine/utils/path_resolver.dart';
import 'package:path/path.dart' as p;
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

/// Where a draft is in its publish lifecycle.
///
/// [scheduled] marks the publish copy of a post whose signed event waits for
/// a future publish time; the queue state itself lives in the
/// `scheduled_posts` table (#3538). It is deliberately not [publishing] or
/// [failed], so startup resume and the Drafts list leave it alone.
enum PublishStatus {
  draft,
  publishing,
  failed,
  published,
  scheduled,

  /// A device-only recording. The Library can edit this row, but it is
  /// ineligible for delivery, scheduling, sharing and library backups.
  localOnly,
}

class DivineVideoDraft {
  const DivineVideoDraft({
    required this.id,
    required this.clips,
    required this.title,
    required this.description,
    required this.hashtags,
    required this.selectedApproach,
    required this.createdAt,
    required this.lastModified,
    required this.publishStatus,
    required this.publishAttempts,
    this.publishError,
    this.sourceDraftId,
    this.challengeContext,
    this.publishedVideoEvent,
    this.allowAudioReuse = false,
    this.allowVideoReuse = true,
    this.expireTime,
    this.postsPrivately = false,
    this.scheduledAt,
    this.proofManifestJson,
    this.editorStateHistory = const {},
    this.editorEditingParameters = const {},
    this.finalRenderedClip,
    this.finalRenderVersion = currentFinalRenderVersion,
    this.collaboratorPubkeys = const {},
    this.inspiredByVideo,
    this.inspiredByNpubs = const [],
    this.ideasTranscript,
    this.captionMentions = const [],
    this.clipSourceCredits = const [],
    this.selectedSound,
    this.audioShareAttribution,
    this.contentWarning,
    this.videoReplyContext,
    this.collabRoomId,
    this.shareReplyToFeed = false,
    this.thumbnailTimestamp,
    this.customThumbnailPath,
    this.seriesSelection,
    this.pendingSeries,
    this.maxOutputDuration,
    this.seriesVideoEdit,
    this.seriesParts = const {},
    this.seriesCuts = const [],
    this.seriesPartsPublished = 0,
    this.seriesEpisodeNotAdded,
    this.seriesPublishedUntil,
    this.seriesCheckpoint = const SeriesCheckpoint(),
  });

  factory DivineVideoDraft.create({
    required List<DivineVideoClip> clips,
    required String title,
    required String description,
    required Set<String> hashtags,
    required String selectedApproach,
    bool allowAudioReuse = false,
    bool allowVideoReuse = true,
    Duration? expireTime,
    DateTime? scheduledAt,
    bool localOnly = false,
    String? id,
    String? sourceDraftId,
    String? proofManifestJson,
    Map<String, dynamic>? editorStateHistory,
    Map<String, dynamic>? editorEditingParameters,
    DivineVideoClip? finalRenderedClip,
    Set<String> collaboratorPubkeys = const {},
    InspiredByInfo? inspiredByVideo,
    List<String> inspiredByNpubs = const [],
    IdeasTranscript? ideasTranscript,
    List<CaptionMention> captionMentions = const [],
    List<ClipSourceCredit> clipSourceCredits = const [],
    AudioEvent? selectedSound,
    AudioShareAttribution? audioShareAttribution,
    String? contentWarning,
    VideoReplyContext? videoReplyContext,
    String? collabRoomId,
    bool shareReplyToFeed = false,
    Duration? thumbnailTimestamp,
    String? customThumbnailPath,
    ChallengeRecordingContext? challengeContext,
    VideoSeriesSelection? seriesSelection,
    NewVideoSeries? pendingSeries,
    Duration? maxOutputDuration,
    SeriesVideoEdit? seriesVideoEdit,
    Map<int, VideoSeriesPartDetails> seriesParts = const {},
    List<Duration> seriesCuts = const [],
    int seriesPartsPublished = 0,
    String? seriesEpisodeNotAdded,
    Duration? seriesPublishedUntil,
    SeriesCheckpoint seriesCheckpoint = const SeriesCheckpoint(),
  }) {
    final now = DateTime.now();
    return DivineVideoDraft(
      id: id ?? 'draft_${now.millisecondsSinceEpoch}',
      clips: clips,
      title: title,
      description: description,
      hashtags: hashtags,
      selectedApproach: selectedApproach,
      createdAt: now,
      lastModified: now,
      allowAudioReuse: allowAudioReuse,
      allowVideoReuse: allowVideoReuse,
      expireTime: expireTime,
      scheduledAt: localOnly ? null : scheduledAt,
      publishStatus: localOnly ? PublishStatus.localOnly : PublishStatus.draft,
      publishAttempts: 0,
      sourceDraftId: sourceDraftId,
      proofManifestJson: proofManifestJson,
      editorStateHistory: editorStateHistory ?? const {},
      editorEditingParameters: editorEditingParameters ?? const {},
      finalRenderedClip: finalRenderedClip,
      collaboratorPubkeys: collaboratorPubkeys,
      inspiredByVideo: inspiredByVideo,
      inspiredByNpubs: inspiredByNpubs,
      ideasTranscript: ideasTranscript,
      captionMentions: captionMentions,
      clipSourceCredits: clipSourceCredits,
      selectedSound: selectedSound,
      audioShareAttribution: audioShareAttribution,
      contentWarning: contentWarning,
      videoReplyContext: videoReplyContext,
      collabRoomId: collabRoomId,
      challengeContext: challengeContext,
      shareReplyToFeed: shareReplyToFeed,
      thumbnailTimestamp: thumbnailTimestamp,
      customThumbnailPath: customThumbnailPath,
      seriesSelection: seriesSelection,
      pendingSeries: pendingSeries,
      maxOutputDuration: maxOutputDuration,
      seriesVideoEdit: seriesVideoEdit,
      seriesParts: seriesParts,
      seriesCuts: seriesCuts,
      seriesPartsPublished: seriesPartsPublished,
      seriesEpisodeNotAdded: seriesEpisodeNotAdded,
      seriesPublishedUntil: seriesPublishedUntil,
      seriesCheckpoint: seriesCheckpoint,
    );
  }

  factory DivineVideoDraft.fromJson(
    Map<String, dynamic> json,
    String documentsPath, {
    bool useOriginalPath = false,
  }) {
    final List<DivineVideoClip> clips = [];

    // Backward compatibility: Handle old draft format with single videoFilePath
    // instead of the newer clips array format
    if (json['videoFilePath'] != null) {
      final now = DateTime.now();
      final targetAspectRatio = AspectRatio.values.firstWhere(
        (e) => e.name == json['aspectRatio'],
        orElse: () => AspectRatio.square,
      );

      clips.add(
        DivineVideoClip(
          id: 'draft_${now.millisecondsSinceEpoch}',
          video: EditorVideo.file(
            resolvePath(
              json['videoFilePath'] as String,
              documentsPath,
              useOriginalPath: useOriginalPath,
            ),
          ),
          duration: .zero,
          recordedAt: DateTime.parse(json['createdAt'] as String),
          originalAspectRatio: targetAspectRatio.value,
          targetAspectRatio: targetAspectRatio,
        ),
      );
    } else {
      clips.addAll(
        List.from(json['clips'] as Iterable? ?? []).map(
          (jsonClip) => DivineVideoClip.fromJson(
            jsonClip as Map<String, dynamic>,
            documentsPath,
            useOriginalPath: useOriginalPath,
          ),
        ),
      );
    }

    final seriesJson = json['series'];
    final seriesSelection = VideoSeriesSelection.fromJson(seriesJson);
    if (seriesJson != null && seriesSelection == null) {
      Log.warning(
        'Draft ${json['id']} has a series it cannot read, so it publishes in '
        'none: $seriesJson',
        name: 'VineDraft',
        category: LogCategory.video,
      );
    }

    return DivineVideoDraft(
      id: json['id'] as String,
      clips: clips,
      title: json['title'] as String,
      description: json['description'] as String,
      hashtags: Set<String>.from(json['hashtags'] as Iterable),
      selectedApproach: json['selectedApproach'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastModified: DateTime.parse(json['lastModified'] as String),
      expireTime: json['expireTime'] != null
          ? Duration(milliseconds: json['expireTime'] as int)
          : null,
      scheduledAt: json['scheduledAt'] != null
          ? DateTime.parse(json['scheduledAt'] as String).toUtc()
          : null,
      publishStatus: json['publishStatus'] != null
          ? PublishStatus.values.byName(json['publishStatus'] as String)
          : PublishStatus.draft, // Migration: default for old drafts
      allowAudioReuse: json['allowAudioReuse'] as bool? ?? false,
      allowVideoReuse: json['allowVideoReuse'] as bool? ?? true,
      postsPrivately: json['postsPrivately'] as bool? ?? false,
      publishError: json['publishError'] as String?,
      publishAttempts: json['publishAttempts'] as int? ?? 0,
      sourceDraftId: json['sourceDraftId'] as String?,
      challengeContext: json['challengeContext'] == null
          ? null
          : ChallengeRecordingContext.fromJson(
              json['challengeContext'] as Map<String, dynamic>,
            ),
      publishedVideoEvent: json['publishedVideoEvent'] as String?,
      proofManifestJson: json['proofManifestJson'] as String?,
      // Expanded after the paths resolve, so the resolver walks each shared
      // meta once too. The detached-clip repairs run here, where every draft
      // is read, rather than where the editor mounts it.
      editorStateHistory: expandEditorStateHistory(
        DetachedClipLayerData.withRestoredDetachedClipExportMeta(
          DetachedClipLayerData.withRotatableDetachedClips(
            resolveAudioPaths(
              (json['editorStateHistory'] as Map<String, dynamic>?) ?? const {},
              documentsPath,
              useOriginalPath: useOriginalPath,
            ),
          ),
        ),
      ),
      // Carries its own copy of every clip's manifest, interned the same way.
      editorEditingParameters: expandProofManifests(
        resolveAudioPaths(
          (json['editorEditingParameters'] as Map<String, dynamic>?) ??
              const {},
          documentsPath,
          useOriginalPath: useOriginalPath,
        ),
      ),
      finalRenderedClip: json['finalRenderedClip'] != null
          ? DivineVideoClip.fromJson(
              json['finalRenderedClip'] as Map<String, dynamic>,
              documentsPath,
              useOriginalPath: useOriginalPath,
            )
          : null,
      // Renders saved before the version was stamped count as the oldest.
      finalRenderVersion: json['finalRenderVersion'] as int? ?? 0,
      collaboratorPubkeys: json['collaboratorPubkeys'] != null
          ? Set<String>.from(json['collaboratorPubkeys'] as Iterable)
          : const {},
      inspiredByVideo: json['inspiredByVideo'] != null
          ? InspiredByInfo.fromJson(
              json['inspiredByVideo'] as Map<String, dynamic>,
            )
          : null,
      inspiredByNpubs: _inspiredByNpubsFromJson(json),
      ideasTranscript: IdeasTranscript.fromJson(json['ideasTranscript']),
      captionMentions: CaptionMention.listFromJson(json['captionMentions']),
      clipSourceCredits: ClipSourceCredit.listFromJson(
        json['clipSourceCredits'],
      ),
      // New format: full AudioEvent object
      // Old format (selectedAudioEventId/selectedAudioRelay) is ignored -
      // user must re-select sound if loading old draft
      selectedSound: json['selectedSound'] != null
          ? AudioEvent.fromJson(
              resolveAudioPaths(
                json['selectedSound'] as Map<String, dynamic>,
                documentsPath,
                useOriginalPath: useOriginalPath,
              ),
            )
          : null,
      audioShareAttribution: json['audioShareAttribution'] is Map
          ? AudioShareAttribution.fromJson(
              Map<String, dynamic>.from(json['audioShareAttribution'] as Map),
            )
          : null,
      contentWarning: json['contentWarning'] as String?,
      videoReplyContext: json['videoReplyContext'] != null
          ? VideoReplyContext.fromJson(
              json['videoReplyContext'] as Map<String, dynamic>,
            )
          : null,
      collabRoomId: json['collabRoomId'] as String?,
      shareReplyToFeed: json['shareReplyToFeed'] as bool? ?? false,
      thumbnailTimestamp: json['thumbnailTimestamp'] != null
          ? Duration(milliseconds: json['thumbnailTimestamp'] as int)
          : null,
      maxOutputDuration: switch (json['maxOutputDurationMs']) {
        final int ms when ms > 0 => Duration(milliseconds: ms),
        _ => null,
      },
      seriesVideoEdit: SeriesVideoEdit.fromJson(json['seriesVideoEdit']),
      seriesParts: videoSeriesPartsFromJson(json['seriesParts']),
      seriesCuts: [
        if (json['seriesCutsMs'] case final List<dynamic> cuts)
          for (final cut in cuts)
            if (cut case final int ms when ms > 0) Duration(milliseconds: ms),
      ],
      seriesPartsPublished: switch (json['seriesPartsPublished']) {
        final int count when count > 0 => count,
        _ => 0,
      },
      seriesEpisodeNotAdded: switch (json['seriesEpisodeNotAdded']) {
        final String episode when episode.isNotEmpty => episode,
        _ => null,
      },
      seriesCheckpoint: SeriesCheckpoint.fromJson(json['seriesCheckpoint']),
      seriesPublishedUntil: switch (json) {
        {'seriesPublishedUntilUs': final int us} when us >= 0 => Duration(
          microseconds: us,
        ),
        // Drafts saved before the end was kept to the microsecond.
        {'seriesPublishedUntilMs': final int ms} when ms >= 0 => Duration(
          milliseconds: ms,
        ),
        _ => null,
      },
      customThumbnailPath: resolvePath(
        json['customThumbnailPath'] as String?,
        documentsPath,
        useOriginalPath: useOriginalPath,
      ),
      seriesSelection: seriesSelection,
      pendingSeries: switch (VideoSeriesSelection.fromJson(
        json['pendingSeries'],
      )) {
        final NewVideoSeries pending when pending.address != null => pending,
        _ => null,
      },
    );
  }

  /// Rebuilds a draft from its [row] and [clipRows].
  ///
  /// Publish bookkeeping is taken from the row columns, not the `data` blob.
  /// `DraftsDao.updatePublishStatus` writes only the columns, so after a
  /// background publish fails or parks a draft the blob still holds the status
  /// from the last full save — and a draft stuck at `publishing` is filtered
  /// out of the library, stranding the video (#6833).
  factory DivineVideoDraft.fromDriftRow({
    required DraftRow row,
    required List<ClipRow> clipRows,
    required String documentsPath,
  }) {
    final draftJson = json.decode(row.data) as Map<String, dynamic>
      ..['publishStatus'] = row.publishStatus
      ..['publishError'] = row.publishError
      ..['publishAttempts'] = row.publishAttempts
      ..['lastModified'] = row.lastModified.toIso8601String();

    // Reconstruct clips from clip rows
    final clips = clipRows.map((clipRow) {
      final clipJson = json.decode(clipRow.data) as Map<String, dynamic>;
      return DivineVideoClip.fromJson(clipJson, documentsPath);
    }).toList();

    final draft = DivineVideoDraft.fromJson(draftJson, documentsPath);
    return draft.copyWith(clips: clips, skipUpdateLastModified: true);
  }

  final List<DivineVideoClip> clips;
  final String id;
  final String title;
  final String description;
  final Set<String> hashtags;
  final String selectedApproach;
  final DateTime createdAt;
  final DateTime lastModified;
  final Duration? expireTime;

  /// Whether publishing uploads the video for its creator alone instead of
  /// posting it. Kept with the draft, so a retry after a restart never posts
  /// it to everyone.
  final bool postsPrivately;

  /// The requested publish time (UTC), or null to post immediately.
  ///
  /// An input to the publish flow: the signed event carries it as
  /// `created_at`, and `scheduled_posts` becomes the record of truth from
  /// then on.
  final DateTime? scheduledAt;
  final PublishStatus publishStatus;
  final String? proofManifestJson;
  final String? publishError;
  final String? sourceDraftId;

  /// Rules reviewed before recording; never inherited by unrelated duplicates.
  final ChallengeRecordingContext? challengeContext;

  /// Recovery evidence for a successful video whose challenge handoff needs
  /// retry. A published draft never starts another video upload.
  final String? publishedVideoEvent;
  final int publishAttempts;
  final bool allowAudioReuse;

  /// Whether others may add the published video to their clips.
  final bool allowVideoReuse;

  final Map<String, dynamic> editorStateHistory;
  final Map<String, dynamic> editorEditingParameters;

  /// What the social stickers on the video add to the post, read from the
  /// current step of [editorStateHistory]: the layers a draft is rendered
  /// with. [editorEditingParameters] only changes on Done, so it misses a
  /// sticker added or deleted after that.
  ///
  /// Reads the whole history, so read it once per publish.
  ///
  /// Throws whatever [ImportStateHistory.fromMap] throws for a history it
  /// cannot read, such as a [TypeError]; a post must not go out without the
  /// tags its stickers show.
  SocialStickerCredits get stickerCredits =>
      SocialStickerCredits.fromEditorHistory(editorStateHistory);

  /// The final rendered clip ready for publishing.
  /// Cached to avoid re-rendering when no changes are made.
  final DivineVideoClip? finalRenderedClip;

  /// The [currentFinalRenderVersion] in force when [finalRenderedClip] was
  /// rendered.
  final int finalRenderVersion;

  /// Bumped when a `pro_video_editor` upgrade changes final renders enough to
  /// render every finished draft again, on every platform, instead of restoring
  /// or publishing the one an older build cached.
  ///
  /// Not bumped for the iOS/macOS transition fixes in 2.67.1 and 2.67.5: a
  /// draft finished before them keeps its video until it is edited.
  ///
  /// v1: pro_video_editor 2.13.2 stops concurrent renders on iOS/macOS sharing
  /// one compositor config (#9338), so a final render from an earlier build
  /// can carry a preview render's crop, filters or overlays.
  /// v2: pro_video_editor 2.14.1–2.15.0 fix an HDR color cast and upside-down
  /// portrait clips in compositions on iOS/macOS, and a dip transition under a
  /// letterbox on every platform, so an earlier final render can carry any of
  /// them.
  /// v3: pro_video_editor 2.62.0 turns a final render louder than -14 LUFS
  /// down to it (#10252), so an earlier final render can be far louder.
  static const currentFinalRenderVersion = 3;

  /// Whether [finalRenderedClip] was cached by an older renderer and has to
  /// be rendered again before it is restored or published.
  bool get hasStaleFinalRender =>
      finalRenderedClip != null &&
      finalRenderVersion != currentFinalRenderVersion;

  /// Pubkeys of collaborators tagged in this video.
  final Set<String> collaboratorPubkeys;

  /// Reference to a specific video that inspired this one (a-tag).
  final InspiredByInfo? inspiredByVideo;

  /// NIP-27 npub references for the creators this video credits.
  final List<String> inspiredByNpubs;

  /// The creator named by the NIP-27 content line, or null when none is set.
  String? get inspiredByNpub =>
      inspiredByNpubs.isEmpty ? null : inspiredByNpubs.first;

  /// Accounts the author picked from the caption's mention autocomplete.
  ///
  /// Carries the pubkey the author actually chose, which the typed text
  /// cannot express when two accounts share a display name.
  final List<CaptionMention> captionMentions;

  /// Private transcript used only for publishing ideas.
  final IdeasTranscript? ideasTranscript;

  /// Factual credits for clips reused from published videos.
  final List<ClipSourceCredit> clipSourceCredits;

  /// Currently selected audio event for the video.
  /// Contains the full AudioEvent data including URL, title, and start offset.
  /// Persisted to drafts so the sound selection survives app restarts.
  final AudioEvent? selectedSound;

  /// Public credit used only when publishing a reusable audio event.
  final AudioShareAttribution? audioShareAttribution;

  /// Comma-separated NIP-32 content warning labels for this video.
  final String? contentWarning;

  /// Optional NIP-22/NIP-71 reply target for publishing this video into a
  /// comment thread.
  final VideoReplyContext? videoReplyContext;

  /// The Together room to notify after this video is published.
  final String? collabRoomId;
  final bool shareReplyToFeed;

  /// Position in the video used to generate the thumbnail.
  final Duration? thumbnailTimestamp;

  /// Absolute path to the user-selected cover image.
  ///
  /// Persisted independently of [finalRenderedClip] so the chosen cover
  /// survives the rendered clip being invalidated or cleared (e.g. reopening
  /// a draft and editing it). Stored as a basename in JSON and resolved back
  /// to an absolute path on load, matching the clip path handling (#5181).
  final String? customThumbnailPath;

  /// The series the video is published into, or null for none (#8105).
  final VideoSeriesSelection? seriesSelection;

  /// The new series this draft last asked the relays for, saved before it was
  /// sent and until [seriesSelection] points at it. A retry asks for the same
  /// one, as a relay may have taken it although creating it failed here.
  final NewVideoSeries? pendingSeries;

  /// The longest video this draft renders, when it is a 60s recording that
  /// posts as a series of parts or a [seriesVideoEdit]; `null` for a single
  /// video of at most [VideoEditorConstants.maxDuration].
  final Duration? maxOutputDuration;

  /// The published series this draft makes one video of, to save or share;
  /// `null` for a draft of a post. A draft that has one is also
  /// [isLocalOnly], which keeps it out of everything that posts or sends a
  /// draft.
  final SeriesVideoEdit? seriesVideoEdit;

  /// Whether this draft posts as a series of parts rather than one video.
  bool get postsAsSeries =>
      seriesVideoEdit == null &&
      maxOutputDuration != null &&
      maxOutputDuration! > VideoEditorConstants.maxDuration;

  /// What the user set for the parts after the first, keyed by part index;
  /// see [VideoSeriesPartDetails].
  final Map<int, VideoSeriesPartDetails> seriesParts;

  /// Where the user cut a draft that [postsAsSeries] into its parts, as
  /// positions in the rendered video; empty cuts it every
  /// [VideoEditorConstants.seriesPartDuration]. See `videoSeriesPartWindows`.
  final List<Duration> seriesCuts;

  /// How many parts of a draft that [postsAsSeries] are already out, so a
  /// retry goes on with the next part instead of posting the first again.
  final int seriesPartsPublished;

  /// The address (`34236:<pubkey>:<d-tag>`) of the part after the
  /// [seriesPartsPublished] ones when its video is out but its series does
  /// not hold it yet. A retry adds it to the series before it counts the part,
  /// and does not post the part again.
  final String? seriesEpisodeNotAdded;

  /// End of the posted prefix in this render, including a pending series
  /// append. A reorder can leave a zero prefix with other posted stretches
  /// in [seriesCheckpoint]. Older drafts may have only an episode count.
  final Duration? seriesPublishedUntil;

  /// Posted sources carried across edits, including those moved past the
  /// first unpublished frame.
  final SeriesCheckpoint seriesCheckpoint;

  /// Pin the latest posted prefix to the source timeline before editing it.
  SeriesCheckpoint get seriesProgress =>
      seriesCheckpoint.withPrefix(clips, seriesResumePosition);

  /// A pending append is already public and has no new metadata to sign.
  VideoSeriesPartPlan get remainingSeriesPlan => _seriesPlan(
    published: seriesPartsPublished + (seriesEpisodeNotAdded == null ? 0 : 1),
    publishedUntil: seriesPublishedUntil,
    publishedWindows: seriesCheckpoint.publishedWindows(
      clips,
      publishedUntil: seriesPublishedUntil,
      renderedDuration: finalRenderedClip?.duration,
    ),
  );

  VideoSeriesPartPlan _seriesPlan({
    int published = 0,
    Duration? publishedUntil,
    List<VideoSeriesPartWindow> publishedWindows = const [],
  }) => VideoSeriesPartPlan.remaining(
    total: TransitionTimelineMap.fromClips(
      clips,
      maxOutputDuration: maxOutputDuration ?? VideoEditorConstants.maxDuration,
    ).loopPoint,
    renderedDuration: finalRenderedClip?.duration,
    cuts: seriesCuts,
    published: published,
    publishedUntil: publishedUntil,
    publishedWindows: publishedWindows,
  );

  /// Resolve count-only drafts against the original cuts before the editor
  /// can move them or remove footage.
  Duration? get seriesResumePosition {
    if (seriesPublishedUntil != null || !postsAsSeries) {
      return seriesPublishedUntil;
    }
    final posted =
        seriesPartsPublished + (seriesEpisodeNotAdded == null ? 0 : 1);
    if (posted == 0) return null;
    final windows = _seriesPlan().windows;
    return posted <= windows.length ? windows[posted - 1].end : null;
  }

  /// The checkpoint expressed on a replacement timeline, including when
  /// media validation drops a missing source before a Library post.
  Duration? seriesPublishedUntilFor(List<DivineVideoClip> edited) =>
      seriesProgress.prefixAfterEdit(
        until: seriesResumePosition,
        original: clips,
        edited: edited,
      );

  /// Check if this draft has ProofMode data
  bool get hasProofMode => proofManifestJson != null;

  /// Get deserialized NativeProofData (null if not present or invalid JSON)
  /// This is the new ProofMode format using native libraries
  NativeProofData? get nativeProof {
    if (proofManifestJson == null) return null;
    try {
      final json = jsonDecode(proofManifestJson!);
      // Check if this is native proof data (has 'videoHash' field)
      if (json is Map<String, dynamic> && json.containsKey('videoHash')) {
        return NativeProofData.fromJson(json);
      }
      return null;
    } catch (e) {
      Log.error(
        'Failed to parse NativeProofData: $e',
        name: 'VineDraft',
        category: LogCategory.system,
      );
      return null;
    }
  }

  DivineVideoDraft copyWith({
    List<DivineVideoClip>? clips,
    String? id,
    String? title,
    String? description,
    Set<String>? hashtags,
    PublishStatus? publishStatus,
    String? publishError,
    bool clearPublishError = false,
    String? sourceDraftId,
    bool clearSourceDraftId = false,
    ChallengeRecordingContext? challengeContext,
    bool clearChallengeContext = false,
    String? publishedVideoEvent,
    Duration? expireTime,
    bool clearExpireTime = false,
    bool? postsPrivately,
    DateTime? scheduledAt,
    bool clearScheduledAt = false,
    bool? allowAudioReuse,
    bool? allowVideoReuse,
    int? publishAttempts,
    String? proofManifestJson,
    bool clearProofManifestJson = false,
    Map<String, dynamic>? editorStateHistory,
    Map<String, dynamic>? editorEditingParameters,
    DivineVideoClip? finalRenderedClip,
    bool clearFinalRenderedClip = false,
    int? finalRenderVersion,
    Set<String>? collaboratorPubkeys,
    InspiredByInfo? inspiredByVideo,
    List<String>? inspiredByNpubs,
    IdeasTranscript? ideasTranscript,
    List<CaptionMention>? captionMentions,
    List<ClipSourceCredit>? clipSourceCredits,
    AudioEvent? selectedSound,
    bool clearSelectedSound = false,
    Object? audioShareAttribution = _sentinel,
    Object? contentWarning = _sentinel,
    Object? videoReplyContext = _sentinel,
    bool? shareReplyToFeed,
    Duration? thumbnailTimestamp,
    bool clearThumbnailTimestamp = false,
    String? customThumbnailPath,
    bool clearCustomThumbnailPath = false,
    Object? seriesSelection = _sentinel,
    Object? pendingSeries = _sentinel,
    Duration? maxOutputDuration,
    bool clearMaxOutputDuration = false,
    Map<int, VideoSeriesPartDetails>? seriesParts,
    List<Duration>? seriesCuts,
    int? seriesPartsPublished,
    String? seriesEpisodeNotAdded,
    bool clearSeriesEpisodeNotAdded = false,
    Duration? seriesPublishedUntil,
    SeriesCheckpoint? seriesCheckpoint,
    bool skipUpdateLastModified = false,
  }) => DivineVideoDraft(
    id: id ?? this.id,
    clips: clips ?? this.clips,
    title: title ?? this.title,
    description: description ?? this.description,
    hashtags: hashtags ?? this.hashtags,
    selectedApproach: selectedApproach,
    createdAt: createdAt,
    lastModified: skipUpdateLastModified ? lastModified : DateTime.now(),
    expireTime: clearExpireTime ? null : (expireTime ?? this.expireTime),
    postsPrivately: postsPrivately ?? this.postsPrivately,
    scheduledAt: clearScheduledAt ? null : (scheduledAt ?? this.scheduledAt),
    allowAudioReuse: allowAudioReuse ?? this.allowAudioReuse,
    allowVideoReuse: allowVideoReuse ?? this.allowVideoReuse,
    publishStatus: publishStatus ?? this.publishStatus,
    publishError: clearPublishError
        ? null
        : (publishError ?? this.publishError),
    challengeContext: clearChallengeContext
        ? null
        : (challengeContext ?? this.challengeContext),
    publishedVideoEvent: publishedVideoEvent ?? this.publishedVideoEvent,
    sourceDraftId: clearSourceDraftId
        ? null
        : (sourceDraftId ?? this.sourceDraftId),
    publishAttempts: publishAttempts ?? this.publishAttempts,
    proofManifestJson: clearProofManifestJson
        ? null
        : (proofManifestJson ?? this.proofManifestJson),
    editorStateHistory: editorStateHistory ?? this.editorStateHistory,
    editorEditingParameters:
        editorEditingParameters ?? this.editorEditingParameters,
    finalRenderedClip: clearFinalRenderedClip
        ? null
        : (finalRenderedClip ?? this.finalRenderedClip),
    // A render handed in here was just produced by this build.
    finalRenderVersion:
        finalRenderVersion ??
        (finalRenderedClip != null
            ? currentFinalRenderVersion
            : this.finalRenderVersion),
    collaboratorPubkeys: collaboratorPubkeys ?? this.collaboratorPubkeys,
    inspiredByVideo: inspiredByVideo ?? this.inspiredByVideo,
    inspiredByNpubs: inspiredByNpubs ?? this.inspiredByNpubs,
    ideasTranscript: ideasTranscript ?? this.ideasTranscript,
    captionMentions: captionMentions ?? this.captionMentions,
    clipSourceCredits: clipSourceCredits ?? this.clipSourceCredits,
    selectedSound: clearSelectedSound
        ? null
        : (selectedSound ?? this.selectedSound),
    audioShareAttribution: audioShareAttribution == _sentinel
        ? this.audioShareAttribution
        : audioShareAttribution as AudioShareAttribution?,
    contentWarning: contentWarning == _sentinel
        ? this.contentWarning
        : contentWarning as String?,
    videoReplyContext: videoReplyContext == _sentinel
        ? this.videoReplyContext
        : videoReplyContext as VideoReplyContext?,
    collabRoomId: collabRoomId,
    shareReplyToFeed: shareReplyToFeed ?? this.shareReplyToFeed,
    thumbnailTimestamp: clearThumbnailTimestamp
        ? null
        : (thumbnailTimestamp ?? this.thumbnailTimestamp),
    customThumbnailPath: clearCustomThumbnailPath
        ? null
        : (customThumbnailPath ?? this.customThumbnailPath),
    seriesSelection: seriesSelection == _sentinel
        ? this.seriesSelection
        : seriesSelection as VideoSeriesSelection?,
    pendingSeries: pendingSeries == _sentinel
        ? this.pendingSeries
        : pendingSeries as NewVideoSeries?,
    maxOutputDuration: clearMaxOutputDuration
        ? null
        : (maxOutputDuration ?? this.maxOutputDuration),
    seriesVideoEdit: seriesVideoEdit,
    seriesParts: seriesParts ?? this.seriesParts,
    seriesCuts: seriesCuts ?? this.seriesCuts,
    seriesPartsPublished: seriesPartsPublished ?? this.seriesPartsPublished,
    seriesEpisodeNotAdded: clearSeriesEpisodeNotAdded
        ? null
        : (seriesEpisodeNotAdded ?? this.seriesEpisodeNotAdded),
    seriesCheckpoint:
        seriesCheckpoint ??
        (clips == null ? this.seriesCheckpoint : seriesProgress),
    seriesPublishedUntil:
        seriesPublishedUntil ??
        (clips == null ||
                (this.finalRenderedClip != null &&
                    !clearFinalRenderedClip &&
                    finalRenderedClip == null)
            ? this.seriesPublishedUntil
            : seriesPublishedUntilFor(clips)),
  );

  static const _sentinel = Object();

  /// Returns an independent copy of this draft as a brand-new project.
  ///
  /// The copy gets a fresh [id] and `createdAt`/`lastModified` timestamps, and
  /// its publish state is reset (`draft` status, no attempts, no error, no
  /// [sourceDraftId]) so it starts clean. Pass [title] to rename the copy,
  /// otherwise the original title is kept.
  ///
  /// Clip and rendered-file references are shared with the source rather than
  /// copied on disk: clips are immutable inputs — edits produce new files or
  /// live in metadata — so the two projects can be edited independently. This
  /// mirrors how a publish copy shares files with its source, and file
  /// reference-counting keeps shared files alive until the last referencing
  /// draft is deleted.
  ///
  /// An RSVP sticker gets a calendar event of its own, so publishing the copy
  /// does not replace the original's event or share its RSVPs.
  DivineVideoDraft duplicate({String? title}) {
    final now = DateTime.now();
    final newRsvpIds = <String, String>{};
    String newRsvpIdOf(String id) =>
        newRsvpIds.putIfAbsent(id, () => const Uuid().v4());
    return DivineVideoDraft(
      id: 'draft_${now.microsecondsSinceEpoch}',
      clips: clips,
      title: title ?? this.title,
      description: description,
      hashtags: hashtags,
      selectedApproach: selectedApproach,
      createdAt: now,
      lastModified: now,
      expireTime: expireTime,
      postsPrivately: postsPrivately,
      allowAudioReuse: allowAudioReuse,
      allowVideoReuse: allowVideoReuse,
      publishStatus: isLocalOnly
          ? PublishStatus.localOnly
          : PublishStatus.draft,
      publishAttempts: 0,
      proofManifestJson: proofManifestJson,
      editorStateHistory: SocialStickerData.withNewRsvpIds(
        editorStateHistory,
        newRsvpIdOf,
      ),
      editorEditingParameters: SocialStickerData.withNewRsvpIds(
        editorEditingParameters,
        newRsvpIdOf,
      ),
      finalRenderedClip: finalRenderedClip,
      finalRenderVersion: finalRenderVersion,
      collaboratorPubkeys: collaboratorPubkeys,
      inspiredByVideo: inspiredByVideo,
      inspiredByNpubs: inspiredByNpubs,
      ideasTranscript: ideasTranscript,
      captionMentions: captionMentions,
      clipSourceCredits: clipSourceCredits,
      selectedSound: selectedSound,
      audioShareAttribution: audioShareAttribution,
      contentWarning: contentWarning,
      videoReplyContext: videoReplyContext,
      shareReplyToFeed: shareReplyToFeed,
      thumbnailTimestamp: thumbnailTimestamp,
      customThumbnailPath: customThumbnailPath,
      // A new minute starts at episode one. Reusing its source list would
      // append already published footage to that same list, so neither the
      // series nor the address in [pendingSeries] goes to the copy.
      seriesSelection: postsAsSeries && seriesSelection is ExistingVideoSeries
          ? null
          : seriesSelection,
      maxOutputDuration: maxOutputDuration,
      seriesVideoEdit: seriesVideoEdit,
      seriesParts: seriesParts,
      seriesCuts: seriesCuts,
    );
  }

  /// Reads the credited-creator list while accepting the legacy scalar key.
  static List<String> _inspiredByNpubsFromJson(Map<String, dynamic> json) {
    final raw = json['inspiredByNpubs'];
    if (raw is List) {
      return raw.whereType<String>().where((n) => n.isNotEmpty).toList();
    }
    final legacy = json['inspiredByNpub'];
    if (legacy is String && legacy.isNotEmpty) return [legacy];
    return const [];
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'clips': clips.map((clip) => clip.toJson()).toList(),
    'title': title,
    'description': description,
    'hashtags': hashtags.toList(),
    'selectedApproach': selectedApproach,
    'createdAt': createdAt.toIso8601String(),
    'lastModified': lastModified.toIso8601String(),
    if (expireTime != null) 'expireTime': expireTime!.inMilliseconds,
    if (postsPrivately) 'postsPrivately': true,
    if (scheduledAt != null)
      'scheduledAt': scheduledAt!.toUtc().toIso8601String(),
    'allowAudioReuse': allowAudioReuse,
    'allowVideoReuse': allowVideoReuse,
    'publishStatus': publishStatus.name,
    'publishError': publishError,
    if (sourceDraftId != null) 'sourceDraftId': sourceDraftId,
    if (challengeContext != null)
      'challengeContext': challengeContext!.toJson(),
    if (publishedVideoEvent != null) 'publishedVideoEvent': publishedVideoEvent,
    'publishAttempts': publishAttempts,
    'proofManifestJson': proofManifestJson,
    // Compacted first so the path rewrite walks each shared meta once.
    if (editorStateHistory.isNotEmpty)
      'editorStateHistory': toPortableAudioPaths(
        compactEditorStateHistory(editorStateHistory),
      ),
    if (editorEditingParameters.isNotEmpty)
      'editorEditingParameters': toPortableAudioPaths(
        compactProofManifests(editorEditingParameters),
      ),
    if (finalRenderedClip != null) ...{
      'finalRenderedClip': finalRenderedClip!.toJson(),
      'finalRenderVersion': finalRenderVersion,
    },
    if (collaboratorPubkeys.isNotEmpty)
      'collaboratorPubkeys': collaboratorPubkeys.toList(),
    if (inspiredByVideo != null) 'inspiredByVideo': inspiredByVideo!.toJson(),
    if (inspiredByNpubs.isNotEmpty) 'inspiredByNpubs': inspiredByNpubs,
    if (ideasTranscript != null) 'ideasTranscript': ideasTranscript!.toJson(),
    if (captionMentions.isNotEmpty)
      'captionMentions': captionMentions
          .map((mention) => mention.toJson())
          .toList(),
    if (clipSourceCredits.isNotEmpty)
      'clipSourceCredits': clipSourceCredits
          .map((credit) => credit.toJson())
          .toList(),
    if (selectedSound != null)
      'selectedSound': toPortableAudioPaths(selectedSound!.toJson()),
    if (audioShareAttribution != null)
      'audioShareAttribution': audioShareAttribution!.toJson(),
    if (contentWarning != null) 'contentWarning': contentWarning,
    if (videoReplyContext != null)
      'videoReplyContext': videoReplyContext!.toJson(),
    if (collabRoomId != null) 'collabRoomId': collabRoomId,
    if (shareReplyToFeed) 'shareReplyToFeed': shareReplyToFeed,
    if (thumbnailTimestamp != null)
      'thumbnailTimestamp': thumbnailTimestamp!.inMilliseconds,
    if (customThumbnailPath != null)
      'customThumbnailPath': p.basename(customThumbnailPath!),
    if (seriesSelection != null) 'series': seriesSelection!.toJson(),
    if (pendingSeries != null) 'pendingSeries': pendingSeries!.toJson(),
    if (maxOutputDuration != null)
      'maxOutputDurationMs': maxOutputDuration!.inMilliseconds,
    if (seriesVideoEdit != null) 'seriesVideoEdit': seriesVideoEdit!.toJson(),
    if (videoSeriesPartsToJson(seriesParts) case final parts
        when parts.isNotEmpty)
      'seriesParts': parts,
    if (seriesCuts.isNotEmpty)
      'seriesCutsMs': [for (final cut in seriesCuts) cut.inMilliseconds],
    if (seriesPartsPublished > 0) 'seriesPartsPublished': seriesPartsPublished,
    if (seriesEpisodeNotAdded != null)
      'seriesEpisodeNotAdded': seriesEpisodeNotAdded,
    if (!seriesCheckpoint.isEmpty)
      'seriesCheckpoint': seriesCheckpoint.toJson(),
    // A retry only posts a saved part again whose cut starts exactly here.
    if (seriesPublishedUntil case final until?)
      'seriesPublishedUntilUs': until.inMicroseconds,
  };

  Set<ContentLabel> get contentWarnings => ContentLabel.fromCsv(contentWarning);

  /// Returns a hardcoded English age string.
  ///
  /// Prefer [localizedDisplayDuration] in UI code where
  /// [AppLocalizations] is available.
  @Deprecated('Use localizedDisplayDuration with AppLocalizations instead')
  String get displayDuration {
    final duration = DateTime.now().difference(createdAt);
    if (duration.inDays > 0) {
      return '${duration.inDays}d ago';
    } else if (duration.inHours > 0) {
      return '${duration.inHours}h ago';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  /// Path to the thumbnail to display as this draft's cover.
  ///
  /// Prefers the durable user-selected cover, then the rendered clip's cover,
  /// and finally the first source clip's thumbnail.
  String? get coverThumbnailPath =>
      customThumbnailPath ??
      finalRenderedClip?.thumbnailPath ??
      (clips.isNotEmpty ? clips.first.galleryThumbnailPath : null);

  bool get hasTitle => title.trim().isNotEmpty;
  bool get hasDescription => description.trim().isNotEmpty;
  bool get hasHashtags => hashtags.isNotEmpty;
  bool get isLocalOnly => publishStatus == PublishStatus.localOnly;
  bool get canRetry => publishStatus == PublishStatus.failed;

  /// Whether the video can be uploaded for its creator alone. A reply, a
  /// Together post, a challenge entry and a series are made for others, and
  /// the episodes of a [seriesVideoEdit] are already out.
  bool get canPostPrivately =>
      !postsAsSeries &&
      seriesVideoEdit == null &&
      videoReplyContext == null &&
      collabRoomId == null &&
      challengeContext == null;

  /// This draft, to be uploaded for its creator alone.
  ///
  /// It drops the choices the editor hides for "Only me": each of them would
  /// reach other people while the video is private.
  DivineVideoDraft asPrivatePost() => copyWith(
    publishStatus: PublishStatus.draft,
    postsPrivately: true,
    clearExpireTime: true,
    clearScheduledAt: true,
    allowAudioReuse: false,
    collaboratorPubkeys: const {},
    seriesSelection: null,
    pendingSeries: null,
    skipUpdateLastModified: true,
  );
  bool get isPublishing => publishStatus == PublishStatus.publishing;
  bool get isScheduled => publishStatus == PublishStatus.scheduled;

  /// Whether the draft can be posted directly from the library.
  ///
  /// Only requires something to publish. A draft without [finalRenderedClip]
  /// is rendered on demand during publish, with its editor layers, timed
  /// filters, tune adjustments and audio restored from [editorStateHistory]
  /// and [editorEditingParameters] first — so posting no longer depends on a
  /// render happening to be cached.
  bool get canPost =>
      clips.isNotEmpty &&
      !isLocalOnly &&
      publishStatus != PublishStatus.published;

  bool get hasEditorStateEdits {
    if (editorStateHistory.isEmpty) return false;

    return ImportStateHistory.fromMap(
          editorStateHistory,
          configs: ImportEditorConfigs(
            // We just need a simple dummy widgetLoader so we can load
            // the history.
            widgetLoader: (id, {meta}) => const SizedBox(),
          ),
        ).editorPosition !=
        -1;
  }

  /// Whether the draft has been edited beyond its initial recording.
  ///
  /// Checks metadata and editor state but ignores clips.
  /// Note: [allowAudioReuse] and [allowVideoReuse] are intentionally
  /// excluded — they are publish-time permission toggles (video reuse defaults
  /// to `true`), not content edits, so flipping one alone should not mark the
  /// draft as edited or trigger autosave.
  bool get hasBeenEdited =>
      clips.isNotEmpty &&
      (isLocalOnly ||
          hasTitle ||
          hasDescription ||
          hasHashtags ||
          hasEditorStateEdits ||
          finalRenderedClip != null ||
          selectedSound != null ||
          audioShareAttribution != null ||
          contentWarning != null ||
          videoReplyContext != null ||
          collaboratorPubkeys.isNotEmpty ||
          inspiredByVideo != null ||
          inspiredByNpubs.isNotEmpty ||
          clipSourceCredits.isNotEmpty ||
          expireTime != null ||
          seriesSelection != null ||
          seriesParts.isNotEmpty);
}
