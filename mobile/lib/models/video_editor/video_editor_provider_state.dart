// ABOUTME: Immutable state model for video editor managing text overlays, sound, and export progress
// ABOUTME: Tracks editing state with export stages and computed properties for UI state

import 'package:flutter/widgets.dart';
import 'package:models/models.dart'
    show AudioEvent, InspiredByInfo, StickerData;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/draft_content_warning_extensions.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/extensions/video_editor_history_extensions.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/caption_hashtags.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/ideas_transcript.dart';
import 'package:openvine/models/video_editor/metadata_size_limit.dart';
import 'package:openvine/models/video_editor/series_checkpoint.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_editor/video_render_failure_reason.dart';
import 'package:openvine/models/video_metadata/video_metadata_expiration.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Immutable state model for the video editor.
///
/// Manages the complete editing state including:
/// - Post metadata (title, description, tags, credits)
/// - The rendered clip and its cover
/// - Audio settings
/// - Processing status
class VideoEditorProviderState {
  /// Creates a video editor state with optional initial values.
  VideoEditorProviderState({
    this.isProcessing = false,
    this.renderFailed = false,
    this.renderFailureReason,
    this.unavailableStickers = const [],
    this.stillStickers = const {},
    this.unavailableLooks = const {},
    this.leftOutLooks = const {},
    this.c2paSigningFailed = false,
    this.isSavingDraft = false,
    this.isPosting = false,
    this.isAutosavedDraft = true,
    this.allowAudioReuse = false,
    this.allowVideoReuse = true,
    this.audioShareAttribution,
    this.shareReplyToFeed = false,
    this.title = '',
    this.description = '',
    this.tags = const {},
    this.publishedTags = const {},
    this.publishedVideoId,
    this.publishedVideoUrl,
    this.publishedHadFlashingLightsWarning = false,
    this.publishedFlashCheck,
    this.captionTags = const {},
    this.seriesTags = const {},
    this.expiration = .notExpire,
    this.scheduledAt,
    this.localOnly = false,
    this.seriesSelection,
    this.pendingSeries,
    bool metadataLimitReached = false,
    this.finalRenderedClip,
    this.editorStateHistory = const {},
    this.editorEditingParameters,
    this.collaboratorPubkeys = const {},
    this.inspiredByVideo,
    this.inspiredByNpubs = const [],
    this.ideasTranscript,
    this.captionMentions = const [],
    this.selectedSound,
    this.muteClipsForSelectedSound = false,
    this.contentWarnings = const {},
    this.proofManifestJson,
    this.thumbnailTimestamp,
    this.customThumbnailPath,
    this.seriesParts = const {},
    this.seriesPartsPublished = 0,
    this.seriesEpisodeNotAdded,
    this.seriesPublishedUntil,
    this.seriesCheckpoint = const SeriesCheckpoint(),
    this.seriesOriginalClips = const [],
    GlobalKey? deleteButtonKey,
  }) : _reportedMetadataLimitReached = metadataLimitReached,
       deleteButtonKey = deleteButtonKey ?? GlobalKey();

  /// Whether a long-running operation (e.g., export, processing) is in
  /// progress.
  final bool isProcessing;

  /// Whether the last render attempt failed to produce a [finalRenderedClip].
  ///
  /// Drives the metadata screen's failure overlay (error + retry) instead of an
  /// endless spinner, so a failed generation can be restarted in place (#6058).
  /// Cleared when a new render starts and whenever [finalRenderedClip] is set or
  /// invalidated.
  final bool renderFailed;

  /// Why the last render failed, when the failure was classified.
  ///
  /// Null while no render has failed and when the failure was an unexpected
  /// exception rather than a [VideoRenderFailedException]. The metadata screen
  /// singles out [VideoRenderFailureReason.insufficientStorage]: "Generation
  /// failed, retry" walks the user into the same wall, so a banner below the
  /// preview asks them to free up space instead (#7125). Follows
  /// [renderFailed]'s lifecycle.
  final VideoRenderFailureReason? renderFailureReason;

  /// The animated stickers that did not download, when that is why the last
  /// render failed. Follows [renderFailed]'s lifecycle.
  final List<StickerData> unavailableStickers;

  /// The asset paths of the animated stickers the user chose to render as
  /// their still image, because they did not download.
  ///
  /// Holds until the user is done in the editor again, and is never stored with
  /// the draft, which keeps them animated.
  final Set<String> stillStickers;

  /// The hashes of the color tables that did not download, when that is why
  /// the last render failed. Follows [renderFailed]'s lifecycle.
  final Set<String> unavailableLooks;

  /// The hashes of the color tables whose looks the user chose to render the
  /// video without, because they did not download. Holds as long as
  /// [stillStickers] does.
  final Set<String> leftOutLooks;

  /// Whether the video renders with less than the editor shows, as the user
  /// chose for this export: a sticker standing still, or without a look.
  bool get hasRenderFallback =>
      stillStickers.isNotEmpty || leftOutLooks.isNotEmpty;

  /// Whether the render produced a clip but no usable content credential /
  /// provenance manifest was attached.
  ///
  /// This is the broad "provenance could not be confirmed" condition, not a
  /// pure signing-error signal: it is true both when C2PA signing itself failed
  /// and when signing succeeded but the ProofMode manifest could not be
  /// generated or read (see [VideoEditorNotifier.c2paSigningFailedFor]). Either
  /// way no usable content credential can be confirmed, so the same recovery
  /// prompt applies.
  ///
  /// Only ever true in builds with signing configured (never in CI). Drives the
  /// "try again or post without provenance" prompt on the metadata screen, or
  /// its notice in a build without a signing token (#6058). Cleared once the
  /// user acts on it, when a new render starts, and whenever
  /// [finalRenderedClip] is invalidated.
  final bool c2paSigningFailed;

  /// Whether a draft save operation is currently in progress.
  final bool isSavingDraft;

  /// Whether a post is being handed off, from the gallery copy through to the
  /// upload starting in the background.
  ///
  /// Covers the gallery copy deliberately: materializing a stop-motion render
  /// takes seconds, and without this the button sits there looking untapped.
  final bool isPosting;

  /// Whether this session is an autosaved draft (vs. a user-saved draft).
  final bool isAutosavedDraft;

  /// GlobalKey for the delete button to enable hit testing.
  final GlobalKey deleteButtonKey;

  /// Video post title displayed in metadata screen.
  final String title;

  /// Video post description providing additional context.
  final String description;

  /// List of hashtags/tags associated with the video for discovery.
  final Set<String> tags;

  /// The tags the published video carried when this edit began, empty for a
  /// new post. Only these may stay on a video above the hashtag limit.
  final Set<String> publishedTags;

  /// Event ID of the published video being edited, or null for a new post.
  final String? publishedVideoId;

  /// Playable URL of the published video being edited, or null for a new post.
  final String? publishedVideoUrl;

  /// Whether the published video carried a flashing-lights warning when this
  /// edit began.
  final bool publishedHadFlashingLightsWarning;

  /// Result of re-measuring the published video for rapid flashing during this
  /// edit session, or null when no check has completed yet.
  final ClipFlashCheck? publishedFlashCheck;

  /// Whether turning off [ContentLabel.flashingLights] while editing this
  /// published post requires running a flash check on the video first.
  bool get requiresFlashCheckToRemoveWarning =>
      publishedHadFlashingLightsWarning &&
      !(publishedFlashCheck?.isCurrent ?? false);

  /// The part of [tags] the caption added, which goes again when the caption
  /// loses its hashtag. Every other tag was there on its own, so typing
  /// through its hashtag leaves it alone.
  final Set<String> captionTags;

  /// The part of [tags] the picked series filled in, which goes again when
  /// another series is picked. A tag the creator removes or had already is
  /// not part of it. Not saved with a draft.
  final Set<String> seriesTags;

  /// Defaults the creator has not claimed in the title or description.
  Set<String> get inheritedOnlyTags => seriesTags.difference(
    captionHashtags(title: title, description: description),
  );

  /// Whether the audio from the original video can be reused in other videos.
  ///
  /// The creator's choice; [offersAudioReuse] is what gets published.
  final bool allowAudioReuse;

  /// Whether the creator lets others add this video to their clips.
  ///
  /// The creator's choice; [offersVideoReuse] is what gets published.
  final bool allowVideoReuse;

  /// Public credit for audio the user chooses to share with this post.
  ///
  /// This is publishable metadata and is intentionally separate from private
  /// saved-library labels and hashtags.
  final AudioShareAttribution? audioShareAttribution;

  /// Whether a video reply should also be eligible for normal feed display.
  ///
  /// The recording is still a single NIP-71 event with reply tags; this only
  /// controls the app-specific visibility marker on that event.
  final bool shareReplyToFeed;

  /// Expiration setting determining when the video post expires.
  final VideoMetadataExpiration expiration;

  /// When the post should go live (UTC), or null to post right away.
  final DateTime? scheduledAt;

  /// Keep this recording in the device's draft library until its creator
  /// explicitly changes the audience.
  final bool localOnly;

  /// A series with live episodes cannot become a device-only recording.
  bool get canChooseAudience =>
      seriesPartsPublished == 0 &&
      seriesPublishedUntil == null &&
      seriesEpisodeNotAdded == null;

  /// The series the post is published into, or null for none (#8105).
  final VideoSeriesSelection? seriesSelection;

  /// See [DivineVideoDraft.pendingSeries].
  final NewVideoSeries? pendingSeries;

  final bool _reportedMetadataLimitReached;

  /// Whether the title, caption, and hashtags exceed the combined byte budget.
  late final bool metadataLimitReached =
      _reportedMetadataLimitReached ||
      exceedsMetadataByteLimit(
        title: title,
        description: description,
        tags: _metadataTagsForLimit(tags: tags, stickerCredits: stickerCredits),
      );

  /// The final rendered clip after all editing and processing operations are
  /// complete.
  /// This represents the video output ready for publishing.
  final DivineVideoClip? finalRenderedClip;

  /// Serialized state history from ProImageEditor for undo/redo restoration.
  final Map<String, dynamic> editorStateHistory;

  /// Serialized editing parameters (filters, drawings, etc.) from ProImageEditor.
  final CompleteParameters? editorEditingParameters;

  /// Pubkeys of collaborators to tag in the published video.
  final Set<String> collaboratorPubkeys;

  /// Reference to a specific video that inspired this one (a-tag).
  final InspiredByInfo? inspiredByVideo;

  /// Ordered NIP-27 npub references for credited creators.
  final List<String> inspiredByNpubs;

  String? get inspiredByNpub =>
      inspiredByNpubs.isEmpty ? null : inspiredByNpubs.first;

  /// Accounts picked from the caption's mention autocomplete.
  final List<CaptionMention> captionMentions;

  /// Private transcript, independent of published subtitles.
  final IdeasTranscript? ideasTranscript;

  /// Currently selected sound for the video.
  /// Contains the full AudioEvent data including URL, title, and start offset.
  /// This is persisted in drafts and used for audio playback during editing.
  ///
  /// It stays when the song is deleted in the timeline, so an undo brings the
  /// song back; [playedSelectedSound] is what the video plays.
  final AudioEvent? selectedSound;

  /// [selectedSound] while the video still plays it, or `null` once the
  /// timeline no longer holds it.
  AudioEvent? get playedSelectedSound {
    if (selectedSound == null) return null;
    return selectedSoundIn(
      editedAudioTracks(
        // The order DraftEditMeta.editMeta reads a saved draft in.
        editMeta:
            activeEditorHistoryMeta(editorStateHistory) ??
            editorEditingParameters?.meta ??
            const {},
        editorStateHistory: editorStateHistory,
      ),
      selectedSound,
    );
  }

  /// Audio that will be credited at publish time, including editor tracks.
  AudioEvent? get audioForAttribution {
    if (playedSelectedSound case final sound?) return sound;
    final tracks = editorEditingParameters?.audioTracksFromMeta ?? const [];
    return tracks.isEmpty ? null : tracks.first;
  }

  /// What the social stickers on the video add to the post, as of the last
  /// time the editor handed over its layers (falling back to the persisted
  /// [editorStateHistory] when a restored draft has layers there but no
  /// completed [editorEditingParameters] yet).
  late final SocialStickerCredits stickerCredits = _resolveStickerCredits(
    editorEditingParameters: editorEditingParameters,
    editorStateHistory: editorStateHistory,
  );

  static SocialStickerCredits _resolveStickerCredits({
    required CompleteParameters? editorEditingParameters,
    required Map<String, dynamic> editorStateHistory,
  }) {
    final paramLayers = editorEditingParameters?.layers ?? const [];
    if (paramLayers.isNotEmpty) {
      return SocialStickerCredits.of(paramLayers);
    }
    try {
      return SocialStickerCredits.fromEditorHistory(editorStateHistory);
    } catch (_) {
      return const SocialStickerCredits();
    }
  }

  static Iterable<String> _metadataTagsForLimit({
    required Set<String> tags,
    required SocialStickerCredits stickerCredits,
  }) => stickerCredits.hashtags.isEmpty
      ? tags
      : stickerCredits.hashtagsWith(tags);

  /// Whether the recorder mutes the clips when it opens the editor, because
  /// this camera session records them against [selectedSound].
  ///
  /// [selectedSound] alone does not say so: a restored draft can have one too,
  /// and its clips keep the volumes they were saved with.
  final bool muteClipsForSelectedSound;

  /// NIP-32 content warning labels the creator picked for self-labeling.
  ///
  /// Holds only their own picks; see [effectiveContentWarningsWith] for what
  /// is published.
  final Set<ContentLabel> contentWarnings;

  /// Content warnings the edit makes mandatory, which the creator cannot turn
  /// off: flashing lights when the final render's flash check found it
  /// flashing beyond WCAG 2.3.1, or, until the render holds a check that
  /// decides (see [flashCheckDecides]), while the video has a flashing
  /// effect on the timeline, or [finalRenderedClip] has one baked in or
  /// shows a flash transition.
  Set<ContentLabel> get requiredContentWarnings => {
    ...effectContentWarnings,
    ...measuredContentWarnings,
  };

  /// Content warnings the video's effects make mandatory: flashing lights
  /// while it has a flashing effect, or [finalRenderedClip] has one baked in
  /// from a clip or a video layer or shows a flash transition (see
  /// [bakedEffectContentWarningsFor]), and holds no flash check that decides
  /// alone. Once it does, the measurement decides instead; see
  /// [flashCheckDecides].
  Set<ContentLabel> get effectContentWarnings =>
      flashCheckDecides(finalRenderedClip)
      ? const {}
      : {
          ...?editorEditingParameters?.requiredContentWarnings,
          ...bakedEffectContentWarningsFor([finalRenderedClip]),
        };

  /// Content warnings the edit makes mandatory until [finalRenderedClip]
  /// holds a flash check that decides alone (see [flashCheckDecides]):
  /// [effectContentWarnings], plus flashing lights while the export of
  /// [clips], which stops at [maxOutputDuration], shows a flash transition
  /// (see [transitionContentWarningsFor]). The clips and where the export
  /// stops live in the clip manager, not in this state.
  ///
  /// Empty while editing an already-published post so clips from an unrelated
  /// capture session cannot bleed into its warnings.
  Set<ContentLabel> editContentWarnings(
    List<DivineVideoClip> clips, {
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
  }) => publishedVideoId != null || flashCheckDecides(finalRenderedClip)
      ? const {}
      : {
          ...effectContentWarnings,
          ...transitionContentWarningsFor(
            clips,
            maxOutputDuration: maxOutputDuration,
          ),
        };

  /// The content warnings a video made of [clips], stopping at
  /// [maxOutputDuration], is published with: the creator's
  /// [contentWarnings], [requiredContentWarnings] and [editContentWarnings].
  Set<ContentLabel> effectiveContentWarningsWith(
    List<DivineVideoClip> clips, {
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
  }) => {
    ...contentWarnings,
    ...requiredContentWarnings,
    ...editContentWarnings(clips, maxOutputDuration: maxOutputDuration),
  };

  /// Content warnings the measurement of [finalRenderedClip] or the published
  /// video ([publishedFlashCheck]) makes mandatory: flashing lights when the
  /// flash check found the video flashing beyond WCAG 2.3.1, whether from an
  /// effect or from what was filmed.
  Set<ContentLabel> get measuredContentWarnings => {
    ...measuredContentWarningsFor(finalRenderedClip),
    if (publishedFlashCheck?.flashes ?? false) ContentLabel.flashingLights,
  };

  /// ProofMode attestation manifest JSON for the final rendered clip.
  final String? proofManifestJson;

  /// User-selected cover position in the rendered video timeline.
  ///
  /// Persisted independently of [finalRenderedClip] so the chosen cover
  /// survives a re-render — when the clip is invalidated and rebuilt (e.g.
  /// reopening a draft and pressing Done), the rendered clip is recreated at
  /// its default frame, but this timestamp re-applies the selected cover.
  final Duration? thumbnailTimestamp;

  /// Absolute path to the user-selected cover image.
  ///
  /// Kept separate from [finalRenderedClip] so cover displays (drafts list,
  /// profile grid) survive the rendered clip being cleared on invalidation.
  final String? customThumbnailPath;

  /// What the user set for the parts after the first of a 60s recording,
  /// keyed by part index. The first part is the post itself and uses
  /// [title], [description] and the cover above.
  final Map<int, VideoSeriesPartDetails> seriesParts;

  /// How many parts of a 60s recording are already out, kept from the draft
  /// it was opened from so posting it again goes on with the next part; see
  /// [DivineVideoDraft.seriesPartsPublished].
  final int seriesPartsPublished;

  /// The part after the [seriesPartsPublished] ones when it is out but not in
  /// its series yet; see [DivineVideoDraft.seriesEpisodeNotAdded].
  final String? seriesEpisodeNotAdded;

  /// Where the parts already out end in the rendered video; see
  /// [DivineVideoDraft.seriesPublishedUntil].
  final Duration? seriesPublishedUntil;
  final SeriesCheckpoint seriesCheckpoint;

  /// Timeline the checkpoint belongs to, unchanged across undo and redo.
  final List<DivineVideoClip> seriesOriginalClips;

  Duration? seriesPublishedUntilFor(List<DivineVideoClip> clips) =>
      seriesCheckpoint.prefixAfterEdit(
        until: seriesPublishedUntil,
        original: seriesOriginalClips,
        edited: clips,
      );

  /// The strip and the metadata guard share the same remaining windows.
  VideoSeriesPartPlan seriesPlanFor(ClipManagerState timeline) {
    if (!timeline.postsAsSeries) return const VideoSeriesPartPlan(windows: []);
    final renderedDuration = finalRenderedClip?.duration;
    final until = seriesPublishedUntilFor(timeline.clips);
    return VideoSeriesPartPlan.remaining(
      total: TransitionTimelineMap.fromClips(
        timeline.clips,
        maxOutputDuration: timeline.maxOutputDuration,
        logClamps: false,
      ).loopPoint,
      renderedDuration: renderedDuration,
      cuts: timeline.seriesCuts,
      published: seriesPartsPublished + (seriesEpisodeNotAdded == null ? 0 : 1),
      publishedUntil: until,
      publishedWindows: seriesCheckpoint.publishedWindows(
        timeline.clips,
        publishedUntil: until,
        renderedDuration: renderedDuration,
      ),
    );
  }

  /// A partial render cannot be posted, even if it contains a valid cut.
  bool needsSeriesRerender(
    ClipManagerState timeline,
    VideoSeriesPartPlan plan,
  ) {
    final rendered = finalRenderedClip;
    if (rendered == null) return false;
    final source = copyWith(clearFinalRenderedClip: true)
        .seriesPlanFor(timeline);
    return plan.missesFootage(source, rendered.duration);
  }

  /// A retry can no longer change the text of an episode already posted.
  bool metadataLimitReachedFor(ClipManagerState timeline) {
    if (!timeline.postsAsSeries) return metadataLimitReached;
    final plan = seriesPlanFor(timeline);
    return (plan.firstIndex == 0 && _reportedMetadataLimitReached) ||
        plan.exceedsMetadataLimit(
          title: title,
          description: description,
          parts: seriesParts,
          tags: stickerCredits.hashtagsWith(tags),
        );
  }

  /// Validates all episodes about to be posted from this timeline.
  bool isValidToPostFor(ClipManagerState timeline) => timeline.postsAsSeries
      ? _readyToPost &&
            !needsSeriesRerender(timeline, seriesPlanFor(timeline)) &&
            !metadataLimitReachedFor(timeline)
      : isValidToPost;

  /// Whether a single video is valid and ready to be posted.
  ///
  /// Returns true if:
  /// - Metadata is within the 64KB limit
  /// - No processing is in progress
  /// - Final rendered clip is available
  /// - Required public audio attribution is valid
  bool get isValidToPost => _readyToPost && !metadataLimitReached;

  bool get _readyToPost =>
      !isProcessing &&
      finalRenderedClip != null &&
      hasValidPublicAudioAttribution;

  bool get requiresPublicAudioAttribution =>
      offersAudioReuse &&
      !reusesExternalAudio &&
      audioForAttribution?.externalSource == null;

  bool get hasValidPublicAudioAttribution =>
      !requiresPublicAudioAttribution ||
      (audioShareAttribution?.isValid ?? false);

  /// Whether the post's sound is licensed without derivatives.
  ///
  /// A clip taken from the video carries every mixed sound along, so check
  /// both the recorder selection and all editor tracks, not just the sound
  /// chosen for attribution.
  bool get soundForbidsDerivatives {
    if (playedSelectedSound?.externalSource?.license.allowsDerivatives ==
        false) {
      return true;
    }
    final tracks = editorEditingParameters?.audioTracksFromMeta ?? const [];
    return tracks.any(
      (track) => track.externalSource?.license.allowsDerivatives == false,
    );
  }

  /// Whether the published video lets others add it to their clips.
  bool get offersVideoReuse => allowVideoReuse && !soundForbidsDerivatives;

  /// Whether the published video offers its audio for reuse.
  ///
  /// The video's audio is one mix, so offering it would offer every sound in
  /// it, including one whose terms forbid derivatives.
  bool get offersAudioReuse => allowAudioReuse && !soundForbidsDerivatives;

  /// Whether the video's audio is reused from *another creator* — a sound the
  /// user is not entitled to re-offer for reuse.
  ///
  /// True only when the selected sound (recorder flow) or an added editor
  /// timeline track references another creator's Nostr event: a reused
  /// original sound (`video_<eventId>`) or a published Kind 1063, i.e. it has
  /// an [AudioEvent.attributionEventId]. Bundled "divine" sounds, self-imported
  /// audio, voice-over takes, and the video's own clip-anchored original sound
  /// are all the user's own to offer, so they keep the toggle. A bundled sound
  /// Divine also published is the exception: it carries that event as its
  /// [AudioEvent.linkedEventId], and the video references the event instead.
  ///
  /// In the reused-from-another case "Publish this sound" ([allowAudioReuse])
  /// is a no-op — the publisher references the source event instead of
  /// republishing the audio under the reusing user — so the metadata toggle is
  /// hidden to match.
  bool get reusesExternalAudio {
    bool isReusedFromAnotherCreator(AudioEvent audio) =>
        !audio.isClipAnchoredOriginalSound && audio.attributionEventId != null;
    final sound = playedSelectedSound;
    if (sound != null && isReusedFromAnotherCreator(sound)) return true;
    final tracks = editorEditingParameters?.audioTracksFromMeta ?? const [];
    return tracks.any(isReusedFromAnotherCreator);
  }

  /// Creates a copy of this state with updated fields.
  ///
  /// All parameters are optional. Only provided fields will be updated,
  /// others retain their current values.
  ///
  /// Use [clearFinalRenderedClip] = true to explicitly set
  /// [finalRenderedClip] to null.
  /// Use [clearInspiredByVideo] = true to explicitly set
  /// [inspiredByVideo] to null.
  /// Use [clearInspiredByNpub] = true to explicitly set
  /// [inspiredByNpub] to null.
  /// Use [clearSelectedSound] = true to explicitly set
  /// [selectedSound] to null.
  VideoEditorProviderState copyWith({
    bool? isProcessing,
    bool? renderFailed,
    VideoRenderFailureReason? renderFailureReason,
    List<StickerData>? unavailableStickers,
    Set<String>? stillStickers,
    Set<String>? unavailableLooks,
    Set<String>? leftOutLooks,
    bool? c2paSigningFailed,
    bool? isSavingDraft,
    bool? isPosting,
    bool? isAutosavedDraft,
    bool? allowAudioReuse,
    bool? allowVideoReuse,
    AudioShareAttribution? audioShareAttribution,
    bool clearAudioShareAttribution = false,
    bool? shareReplyToFeed,
    GlobalKey? deleteButtonKey,
    String? title,
    String? description,
    Set<String>? tags,
    Set<String>? captionTags,
    Set<String>? seriesTags,
    VideoMetadataExpiration? expiration,
    DateTime? scheduledAt,
    bool clearScheduledAt = false,
    bool? localOnly,
    VideoSeriesSelection? seriesSelection,
    bool clearSeriesSelection = false,
    NewVideoSeries? pendingSeries,
    bool clearPendingSeries = false,
    bool? metadataLimitReached,
    DivineVideoClip? finalRenderedClip,
    bool clearFinalRenderedClip = false,
    String? proofManifestJson,
    bool clearProofManifestJson = false,
    Map<String, dynamic>? editorStateHistory,
    CompleteParameters? editorEditingParameters,
    bool clearEditorEditingParameters = false,
    Set<String>? collaboratorPubkeys,
    InspiredByInfo? inspiredByVideo,
    bool clearInspiredByVideo = false,
    List<String>? inspiredByNpubs,
    IdeasTranscript? ideasTranscript,
    List<CaptionMention>? captionMentions,
    bool clearInspiredByNpub = false,
    AudioEvent? selectedSound,
    bool clearSelectedSound = false,
    bool? muteClipsForSelectedSound,
    Set<ContentLabel>? contentWarnings,
    ClipFlashCheck? publishedFlashCheck,
    Duration? thumbnailTimestamp,
    bool clearThumbnailTimestamp = false,
    String? customThumbnailPath,
    bool clearCustomThumbnailPath = false,
    Map<int, VideoSeriesPartDetails>? seriesParts,
    int? seriesPartsPublished,
    String? seriesEpisodeNotAdded,
    bool clearSeriesEpisodeNotAdded = false,
    Duration? seriesPublishedUntil,
    SeriesCheckpoint? seriesCheckpoint,
    List<DivineVideoClip>? seriesOriginalClips,
    bool clearSeriesPublishedUntil = false,
  }) {
    // clearFinalRenderedClip forces renderFailed and c2paSigningFailed back to
    // false below, so passing either as `true` in the same call would be
    // silently dropped. Fail loudly instead of hiding the contradiction.
    assert(
      !clearFinalRenderedClip ||
          (renderFailed != true && c2paSigningFailed != true),
      'clearFinalRenderedClip resets renderFailed and c2paSigningFailed to '
      'false; do not also pass either as true in the same copyWith call.',
    );
    // A produced or invalidated clip always ends the failed state.
    final nextRenderFailed =
        !clearFinalRenderedClip && (renderFailed ?? this.renderFailed);
    final nextTitle = title ?? this.title;
    final nextDescription = description ?? this.description;
    final nextTags = tags ?? this.tags;
    final nextEditorStateHistory =
        editorStateHistory ?? this.editorStateHistory;
    final nextEditorEditingParameters = clearEditorEditingParameters
        ? null
        : editorEditingParameters ?? this.editorEditingParameters;
    final metadataChanged =
        title != null ||
        description != null ||
        tags != null ||
        editorStateHistory != null ||
        editorEditingParameters != null ||
        clearEditorEditingParameters;
    return VideoEditorProviderState(
      isProcessing: isProcessing ?? this.isProcessing,
      renderFailed: nextRenderFailed,
      // The reason cannot outlive the failure it explains.
      renderFailureReason: nextRenderFailed
          ? renderFailureReason ?? this.renderFailureReason
          : null,
      unavailableStickers: nextRenderFailed
          ? unavailableStickers ?? this.unavailableStickers
          : const [],
      stillStickers: stillStickers ?? this.stillStickers,
      unavailableLooks: nextRenderFailed
          ? unavailableLooks ?? this.unavailableLooks
          : const {},
      leftOutLooks: leftOutLooks ?? this.leftOutLooks,
      // Invalidating the rendered clip also drops any pending C2PA prompt.
      c2paSigningFailed:
          !clearFinalRenderedClip &&
          (c2paSigningFailed ?? this.c2paSigningFailed),
      isSavingDraft: isSavingDraft ?? this.isSavingDraft,
      isPosting: isPosting ?? this.isPosting,
      isAutosavedDraft: isAutosavedDraft ?? this.isAutosavedDraft,
      allowAudioReuse: allowAudioReuse ?? this.allowAudioReuse,
      allowVideoReuse: allowVideoReuse ?? this.allowVideoReuse,
      audioShareAttribution: clearAudioShareAttribution
          ? null
          : (audioShareAttribution ?? this.audioShareAttribution),
      shareReplyToFeed: shareReplyToFeed ?? this.shareReplyToFeed,
      deleteButtonKey: deleteButtonKey ?? this.deleteButtonKey,
      title: nextTitle,
      description: nextDescription,
      tags: nextTags,
      publishedTags: publishedTags,
      publishedVideoId: publishedVideoId,
      publishedVideoUrl: publishedVideoUrl,
      publishedHadFlashingLightsWarning: publishedHadFlashingLightsWarning,
      publishedFlashCheck: publishedFlashCheck ?? this.publishedFlashCheck,
      captionTags: captionTags ?? this.captionTags,
      seriesTags: seriesTags ?? this.seriesTags,
      expiration: expiration ?? this.expiration,
      localOnly: localOnly ?? this.localOnly,
      scheduledAt: clearScheduledAt ? null : (scheduledAt ?? this.scheduledAt),
      seriesSelection: clearSeriesSelection
          ? null
          : (seriesSelection ?? this.seriesSelection),
      pendingSeries: clearPendingSeries
          ? null
          : (pendingSeries ?? this.pendingSeries),
      metadataLimitReached:
          metadataLimitReached ??
          (!metadataChanged && _reportedMetadataLimitReached),
      finalRenderedClip: clearFinalRenderedClip
          ? null
          : (finalRenderedClip ?? this.finalRenderedClip),
      editorStateHistory: nextEditorStateHistory,
      editorEditingParameters: nextEditorEditingParameters,
      collaboratorPubkeys: collaboratorPubkeys ?? this.collaboratorPubkeys,
      inspiredByVideo: clearInspiredByVideo
          ? null
          : (inspiredByVideo ?? this.inspiredByVideo),
      ideasTranscript: ideasTranscript ?? this.ideasTranscript,
      captionMentions: captionMentions ?? this.captionMentions,
      inspiredByNpubs: clearInspiredByNpub
          ? const []
          : (inspiredByNpubs ?? this.inspiredByNpubs),
      selectedSound: clearSelectedSound
          ? null
          : (selectedSound ?? this.selectedSound),
      muteClipsForSelectedSound:
          !clearSelectedSound &&
          (muteClipsForSelectedSound ?? this.muteClipsForSelectedSound),
      contentWarnings: contentWarnings ?? this.contentWarnings,
      proofManifestJson: clearProofManifestJson || clearFinalRenderedClip
          ? null
          : proofManifestJson ?? this.proofManifestJson,
      thumbnailTimestamp: clearThumbnailTimestamp
          ? null
          : (thumbnailTimestamp ?? this.thumbnailTimestamp),
      customThumbnailPath: clearCustomThumbnailPath
          ? null
          : (customThumbnailPath ?? this.customThumbnailPath),
      seriesParts: seriesParts ?? this.seriesParts,
      seriesPartsPublished: seriesPartsPublished ?? this.seriesPartsPublished,
      seriesEpisodeNotAdded: clearSeriesEpisodeNotAdded
          ? null
          : (seriesEpisodeNotAdded ?? this.seriesEpisodeNotAdded),
      seriesCheckpoint: seriesCheckpoint ?? this.seriesCheckpoint,
      seriesOriginalClips: seriesOriginalClips ?? this.seriesOriginalClips,
      seriesPublishedUntil: clearSeriesPublishedUntil
          ? null
          : (seriesPublishedUntil ?? this.seriesPublishedUntil),
    );
  }
}
