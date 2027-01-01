// ABOUTME: Riverpod provider for managing video editor state with text overlays and export tracking
// ABOUTME: Exposes EditorNotifier for state mutations and reactive EditorState updates

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:db_client/db_client.dart'
    show ClipsDao, DraftsDao, indicatesFullStorage;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart'
    show
        AudioEvent,
        ClipSourceCredit,
        InspiredByInfo,
        NativeProofData,
        VideoEvent;
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/extensions/complete_parameters_extensions.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/features/creation_analytics/post_details_usage.dart';
import 'package:openvine/l10n/current_app_l10n.dart';
import 'package:openvine/mentions/mention_text_editing.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/models/challenge_recording_context.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/video_editor/caption_hashtags.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/ideas_transcript.dart';
import 'package:openvine/models/video_editor/metadata_size_limit.dart';
import 'package:openvine/models/video_editor/published_video_editor_seed.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_metadata/schedule_time_policy.dart';
import 'package:openvine/models/video_metadata/video_metadata_expiration.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/observability/video_generation_trace.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/editor_background_work.dart';
import 'package:openvine/providers/flash_check_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/file_cleanup_service.dart';
import 'package:openvine/services/video_editor/captured_chroma_key_baker.dart';
import 'package:openvine/services/video_editor/interrupted_render_monitor.dart';
import 'package:openvine/services/video_editor/look_tables.dart';
import 'package:openvine/services/video_editor/sticker_frames.dart';
import 'package:openvine/services/video_editor/video_editor_audio_render.dart';
import 'package:openvine/services/video_editor/video_editor_merge_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_publish/flash_check_service.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
import 'package:openvine/utils/disk_full_error.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/core/models/video/progress_model.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:unified_logger/unified_logger.dart';

/// Debug-only escape hatch to exercise the "regenerate or post without
/// provenance" prompt without a configured signing server or token. Enable with
/// `--dart-define=DIVINE_FORCE_C2PA_PROMPT=true`.
///
/// Off by default and ignored outside debug builds, so CI, integration tests,
/// and release are never affected (#6058).
const bool kForceC2paPromptInDebug =
    kDebugMode && bool.fromEnvironment('DIVINE_FORCE_C2PA_PROMPT');

/// Whether the metadata screen explains the missing ProofSign token instead of
/// offering a regenerate.
///
/// True in a build without the token, where signing can never succeed, unless
/// [kForceC2paPromptInDebug] asks for the regenerate prompt anyway. A provider
/// so widget tests can pick the variant.
final c2paSigningTokenMissingProvider = Provider<bool>(
  (ref) => !C2paSigningService.hasSigningToken && !kForceC2paPromptInDebug,
);

/// Result of a [VideoEditorNotifier.saveAsDraft] attempt.
///
/// Replaces a bare `bool` so the UI can tell a real failure apart from a
/// no-op, and so the failure cause stops hiding behind a generic snackbar.
enum DraftSaveOutcome {
  /// The draft was persisted to local storage.
  saved,

  /// Nothing was saved: another save or a post was running, or the screen or
  /// the editing session ended before this save began.
  alreadyInProgress,

  /// The write exceeded [VideoEditorConstants.draftSaveTimeout] — typically
  /// slow or wedged local storage.
  timedOut,

  /// The write threw an unexpected error. The cause is logged and reported to
  /// Crashlytics.
  failed,
}

/// Thrown by [VideoEditorNotifier.keepAutosaveAsDraft] when the session it was
/// keeping ended first: a reset, an account switch, or the caller's own
/// `isCurrent` check. Nothing failed, so callers stop without reporting it.
class AutosaveSessionChangedException implements Exception {
  /// Creates the exception.
  const AutosaveSessionChangedException();

  @override
  String toString() =>
      'AutosaveSessionChangedException: '
      'the autosave session changed while keeping it';
}

final videoEditorProvider =
    NotifierProvider<VideoEditorNotifier, VideoEditorProviderState>(
      VideoEditorNotifier.new,
    );

/// Exposes the composite render+proof progress stream for the current draft.
///
/// The widget layer should watch this provider instead of importing
/// [VideoEditorRenderService] directly, keeping the UI/service boundary clean.
final StreamProvider<ProgressModel> videoEditorCompositeProgressProvider =
    StreamProvider.autoDispose<ProgressModel>((ref) {
      // draftId is NOT fixed for the session: it has a setter and is
      // reassigned at three sites in this file. Hand the stream a callback so
      // the filter follows the current id instead of the one this provider
      // happened to see first (#8796).
      final notifier = ref.read(videoEditorProvider.notifier);
      return VideoEditorRenderService.compositeProgressStreamById(
        () => notifier.draftId,
      );
    });

/// Manages video editor state and operations.
///
/// Handles:
/// - Draft loading and saving
/// - Video rendering and export
/// - Metadata management
class VideoEditorNotifier extends Notifier<VideoEditorProviderState> {
  /// Debounce duration for metadata autosave to prevent excessive saves.
  static const Duration _autosaveDebounce = Duration(milliseconds: 800);

  /// Current draft ID for save/load operations.
  ChallengeRecordingContext? _challengeContext;

  /// The caller must durably prepare this owner-scoped recording context
  /// before navigating to the recorder. Autosave and publish copies carry it.
  void attachChallengeContext(ChallengeRecordingContext context) {
    if (ref.read(authServiceProvider).currentPublicKeyHex != context.owner) {
      throw StateError('Challenge recording owner changed');
    }
    _challengeContext = context;
  }

  /// The challenge the video is recorded for, or `null` when it is recorded
  /// for none.
  ChallengeRecordingContext? get challengeContext => _challengeContext;

  String? _draftId;
  ({String id, String? sourceId})? _parkedSeries;
  String get draftId => _draftId ?? VideoEditorConstants.autoSaveId;
  set draftId(String? id) {
    _draftId = id;
    if (_parkedSeries?.id != id) _parkedSeries = null;
  }

  Timer? _autosaveTimer;

  /// The creation of the new series a post asked for, while it runs, so a
  /// second tap on Post waits for it instead of creating another.
  Future<ExistingVideoSeries?>? _seriesCreation;

  /// Clip/thumbnail files an autosave stopped referencing this session.
  ///
  /// They may still be reachable through the editor's undo/redo history (e.g.
  /// the pre-split source clip after a split), so deleting them mid-session
  /// breaks undo/redo — it lands on a clip whose source file is gone. We hold
  /// them here and reap them at editor-session end via
  /// [_startDeferredFileCleanup] ([reset], with [build]'s `onDispose` as a
  /// teardown safety net), once the history that could resurrect them no longer
  /// exists. The entry point first waits for autosaves already in flight, so
  /// paths they defer cannot miss that session-end reap. The reaper still runs
  /// each path through the reference check, so a file the user restored (and a
  /// later autosave re-referenced) is kept.
  final Set<String> _deferredFileCleanup = {};

  /// DAOs captured while a valid [Ref] is in scope, so the teardown reaper can
  /// run from `onDispose` without reading providers after disposal.
  DraftsDao? _deferredCleanupDraftsDao;
  ClipsDao? _deferredCleanupClipsDao;
  EditorBackgroundWork? _backgroundWork;

  EditorBackgroundWork get _editorBackgroundWork {
    final existing = _backgroundWork;
    if (existing != null) return existing;
    final backgroundWork = ref.read(editorBackgroundWorkProvider);
    _backgroundWork = backgroundWork;
    return backgroundWork;
  }

  /// Autosaves currently writing deferred orphan paths.
  ///
  /// Session-end cleanup snapshots these operations before it starts, so an
  /// autosave already in flight cannot add paths after the reaper has passed.
  final Set<Future<void>> _activeAutosaves = {};

  /// The autosave writing now, and the one waiting for it to finish.
  ///
  /// Autosaves run one at a time. With a long editor history a save outlasts
  /// the gap between edits, and saves that overlapped each held their own
  /// copy of the whole history, so memory grew with every edit until the OS
  /// killed the app. Every request made while one writes shares the single
  /// waiting save, which writes the state as it is when it starts.
  Future<bool>? _runningAutosave;
  Future<bool>? _waitingAutosave;

  /// A failed write can leave an older recovery row behind. Keep the failure
  /// until a newer write succeeds or this editor session ends.
  AsyncError? _autosaveFailure;

  // An abandoned reaction may still own the autosave's files until its
  // recording has an independent Library row or recovery draft.
  final _reactionRetentions = <Future<void> Function(), Future<void>?>{};

  /// Bumped by [reset], so a waiting autosave of the ended session never
  /// writes the empty state that follows it.
  int _autosaveSession = 0;
  int? _seriesHandoffSession;

  /// What this session's last write of its draft row owned, so the next
  /// autosave need not read the row back to find the files it stops using.
  final DraftOwnedFilesMemo _ownedFilesMemo = DraftOwnedFilesMemo();

  /// Get clip manager notifier.
  ClipManagerNotifier get _clipManager =>
      ref.read(clipManagerProvider.notifier);

  /// Get clips from clip manager.
  List<DivineVideoClip> get _clips => ref.read(clipManagerProvider).clips;

  DraftStorageService get _draftService =>
      ref.read(draftStorageServiceProvider);

  bool get isAutosavedDraft => state.isAutosavedDraft;

  int _renderGeneration = 0;
  int _seriesPickGeneration = 0;
  Future<void>? _activeRenderFuture;

  /// The flash check of [_flashCheckVideo] while it runs; see
  /// [_startFlashCheck].
  Future<void>? _flashCheck;
  EditorVideo? _flashCheckVideo;

  /// Whether Post details is waiting on the final render: set when a render
  /// is started for it, cleared when the user leaves it ([cancelRenderVideo])
  /// or a new editor session starts ([initialize], [reset]).
  ///
  /// Lets [invalidateFinalRenderedClip] render again when background work,
  /// such as a take's provenance signing, lands after the export finished.
  bool _finalRenderAwaited = false;

  /// Bumped by every [invalidateFinalRenderedClip], also while no finished
  /// render exists, so a running render can tell that the edit changed under
  /// it.
  int _editRevision = 0;

  /// When true, [triggerAutosave] is a no-op.
  ///
  /// Set to `true` by [initFromPublishedVideo] and intentionally never reset.
  /// The edit flow runs inside an isolated [ProviderScope], so this notifier
  /// instance is never reused for the capture flow. Draft writes are not
  /// meaningful in the edit flow — the user is updating a published event, not
  /// accumulating a new draft — so suppressing autosave for the lifetime of the
  /// notifier is the correct behaviour.
  bool _suppressAutosave = false;

  // === LIFECYCLE ===

  @override
  VideoEditorProviderState build() {
    _backgroundWork = ref.read(editorBackgroundWorkProvider);
    ref.onDispose(() {
      _autosaveTimer?.cancel();
      // Safety net for files [reset] didn't already reap (e.g. a crash before
      // session end). Best-effort and fire-and-forget: the container is tearing
      // down. On mobile this often never fires (OS kill), which is why [reset]
      // is the primary reaper.
      _startDeferredFileCleanup();
      Log.debug(
        '🧹 VideoEditorNotifier disposed',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
    });
    final audioSharingEnabled = ref
        .read(audioSharingPreferenceServiceProvider)
        .isAudioSharingEnabled;
    return VideoEditorProviderState(allowAudioReuse: audioSharingEnabled);
  }

  /// Invalidate the final rendered clip when content changes.
  ///
  /// Called by ClipManager when clips change, or when editor parameters
  /// change, to ensure a re-render is required before publishing.
  /// Also deletes the rendered file from disk since it's stored in Documents.
  void invalidateFinalRenderedClip() {
    _editRevision++;
    final clip = state.finalRenderedClip;
    if (clip == null) return;

    Log.debug(
      '🔄 Invalidating final rendered clip due to content change',
      name: 'VideoEditorNotifier',
      category: LogCategory.video,
    );
    if (state.isProcessing) {
      runProviderDetached(
        _cancelActiveRender(),
        'cancel the invalidated video render',
        logName: 'VideoEditorNotifier',
      );
    }

    state = state.copyWith(clearFinalRenderedClip: true);
    _renderAgainIfAwaited();
    _deleteRenderedClipFiles(clip);
  }

  /// Discards the finished video when it was made with one of the [blocked]
  /// effects. The editor leaves those out, so that video no longer matches it.
  ///
  /// Saved right away: the draft would otherwise keep the video, and still
  /// post it after "Discard changes".
  void discardVideoWithBlockedEffects(Set<String> blocked) {
    final baked = state.finalRenderedClip?.bakedRemoteEffects ?? const {};
    if (baked.intersection(blocked).isEmpty) return;
    invalidateFinalRenderedClip();
    triggerAutosave();
    runProviderDetached(
      flushPendingAutosave(),
      'save the draft without its withdrawn video',
      logName: 'VideoEditorNotifier',
    );
  }

  /// Deletes a rendered video the edit no longer uses. Renders are stored in
  /// Documents, so nothing else frees the space.
  void _deleteRenderedClipFiles(DivineVideoClip clip) {
    final db = ref.read(databaseProvider);
    _editorBackgroundWork.track(
      FileCleanupService.deleteRecordingClipFiles(
        clip,
        draftsDao: db.draftsDao,
        clipsDao: db.clipsDao,
      ),
    );
  }

  /// Renders again when Post details waits on a render it no longer has:
  /// [invalidateFinalRenderedClip] discarded it, or a post lost it
  /// ([setPosting]).
  ///
  /// The user cannot edit from Post details, so this is background work that
  /// finished after the export, most often the take's provenance signing.
  /// Without a new render the preview spins and Post stays disabled until the
  /// app is restarted.
  void _renderAgainIfAwaited() {
    if (!_finalRenderAwaited) return;
    final generation = _renderGeneration;
    // Deferred past the caller: an invalidation is issued before the change
    // it reports is written to the state the render reads.
    scheduleMicrotask(() {
      if (!ref.mounted || !_finalRenderAwaited) return;
      if (generation != _renderGeneration) return;
      if (state.finalRenderedClip != null || state.isPosting) return;
      runProviderDetached(
        startRenderVideo(),
        'render the discarded final video again',
        logName: 'VideoEditorNotifier',
      );
    });
  }

  /// Initialize the video editor with an optional draft.
  ///
  /// Loads existing draft data if [draftId] is provided, including clips
  /// and metadata.
  Future<void> initialize({String? draftId}) async {
    InterruptedRenderMonitor.noteEditorPhase('editorOpen', restart: true);
    // Reset old editing states but keep metadata
    final audioSharingEnabled = ref
        .read(audioSharingPreferenceServiceProvider)
        .isAudioSharingEnabled;
    state = state.copyWith(
      isProcessing: false,
      renderFailed: false,
      c2paSigningFailed: false,
      isSavingDraft: false,
      isPosting: false,
      allowAudioReuse: audioSharingEnabled,
    );
    _finalRenderAwaited = false;

    // If the editor screen is opened from a draft, we initialize it here.
    if (draftId != null && draftId.isNotEmpty) {
      await restoreDraft(draftId);
    } else {
      Log.info(
        '🎬 Initializing video editor (no draft)',
        name: 'VideoEditorNotifier',
        category: .video,
      );
      final accountLabelService = ref.read(accountLabelServiceProvider);
      await accountLabelService.initialized;
      final accountLabels = accountLabelService.defaultVideoLabels;
      if (accountLabels.isNotEmpty) {
        state = state.copyWith(contentWarnings: accountLabels);
        Log.info(
          '⚠️ Auto-selected content warnings from account labels: '
          '${accountLabels.map((label) => label.value).join(", ")}',
          name: 'VideoEditorNotifier',
          category: LogCategory.video,
        );
      }
    }
    this.draftId = draftId ?? VideoEditorConstants.autoSaveId;
    state = state.copyWith(
      isAutosavedDraft: this.draftId == VideoEditorConstants.autoSaveId,
    );
  }

  /// Camera-mode changes keep the same challenge recording, while ordinary
  /// reset remains a session boundary. A concurrent reset/account switch wins.
  Future<void> resetForRecorderMode({bool keepAutosavedDraft = false}) async {
    final context = _challengeContext;
    final expectedSession = _autosaveSession + 1;
    await reset(keepAutosavedDraft: keepAutosavedDraft);
    if (_autosaveSession == expectedSession &&
        context != null &&
        ref.read(authServiceProvider).currentPublicKeyHex == context.owner) {
      _challengeContext = context;
    }
  }

  /// A recorder opened without a durable challenge context is unrelated work.
  void clearChallengeContext() {
    _challengeContext = null;
  }

  /// Reset editor state and metadata to defaults.
  ///
  /// Also cancels any pending autosave and deletes the autosaved draft
  /// unless [keepAutosavedDraft] is true.
  ///
  /// This is the editor-session boundary (publish, discard, start-over), so it
  /// waits for autosaves already in flight, then reaps any
  /// [_deferredFileCleanup] now that the undo/redo history protecting those
  /// files is gone. [build]'s `onDispose` only fires at container teardown (app
  /// shutdown), which a mobile OS kill routinely skips — relying on it alone
  /// would leak the deferred files for the whole app run.
  Future<void> reset({bool keepAutosavedDraft = false}) async {
    Log.debug(
      '🔄 Resetting editor state',
      name: 'VideoEditorNotifier',
      category: .video,
    );
    final audioSharingEnabled = ref
        .read(audioSharingPreferenceServiceProvider)
        .isAudioSharingEnabled;
    final fallbackRender = state.hasRenderFallback
        ? state.finalRenderedClip
        : null;
    state = VideoEditorProviderState(allowAudioReuse: audioSharingEnabled);
    _finalRenderAwaited = false;
    // A render still running belongs to the session this ends; its result
    // must not land in the next one.
    _renderGeneration++;
    _autosaveTimer?.cancel();
    _autosaveSession++;
    _autosaveFailure = null;
    // New-session requests must not reuse the cancelled session's follow-up.
    // Keep the running save so new work still waits for it instead of overlaps.
    _waitingAutosave = null;
    _ownedFilesMemo.forget();
    draftId = null;
    _challengeContext = null;
    if (!keepAutosavedDraft) {
      await removeAutosavedDraft();
    }
    // The editor keeps this render only for the current export. The usual
    // reference check also protects it if an upload has taken ownership.
    if (fallbackRender != null) {
      _deleteRenderedClipFiles(fallbackRender);
    }
    // Started last, not first: the cleanup reference-checks each path against
    // the drafts table, so it has to run against the state this reset leaves
    // behind. Started before [removeAutosavedDraft], it sees the autosave row
    // that is about to be deleted, keeps the file it references, and cannot
    // retry — [_flushDeferredFileCleanup] empties the deferral set as it goes.
    // [removeAutosavedDraft] logs its own failures instead of throwing, so
    // this still runs on every path.
    _startDeferredFileCleanup();
  }

  // === METADATA ===

  /// Saves corrected ideas context without publishing it as subtitles.
  void updateIdeasTranscript(IdeasTranscript transcript) {
    state = state.copyWith(ideasTranscript: transcript);
    triggerAutosave();
  }

  /// Restores mention bindings only when an ideas undo restores their text.
  void restoreIdeasMentions(List<CaptionMention> mentions) {
    state = state.copyWith(
      captionMentions: pruneCaptionMentions(mentions, state.description),
    );
    triggerAutosave();
  }

  /// Resolves normalized metadata fields, extracted hashtags, and combined
  /// UTF-8 byte size without mutating state.
  ///
  /// Shared by [updateMetadata] and [fitsMetadataLimit] so pre-checks use the
  /// exact same trimming, hashtag extraction, and tag-limit rules as writes.
  ({
    String title,
    String description,
    Set<String> tags,
    Set<String> captionTags,
    int totalBytes,
  })
  _resolveMetadata({String? title, String? description, Set<String>? tags}) {
    // Use raw values for hashtag extraction (before trim)
    final rawTitle = title ?? state.title;
    final rawDescription = description ?? state.description;

    // Trim for storage (after hashtag extraction).
    final cleanedTitle = rawTitle.trim();
    final cleanedDescription = rawDescription.trim();

    // Only extract hashtags when text changes, not when tags are manually edited
    final Set<String> requestedTags;
    var captionTags = state.captionTags;
    if (tags != null) {
      // User manually edited tags - use only what they provided
      requestedTags = HashtagExtractor.normalizeHashtags(tags).toSet();
    } else {
      // Text changed - compare old and new hashtags to only update changed ones
      final oldHashtags = captionHashtags(
        title: state.title,
        description: state.description,
      );
      final newHashtags = captionHashtags(
        title: rawTitle,
        description: rawDescription,
      );

      // Find which hashtags were removed and which were added
      final removedHashtags = oldHashtags.difference(newHashtags);
      final addedHashtags = newHashtags.difference(oldHashtags);

      // A removed hashtag takes away only a tag the caption added. Typing
      // `#tag10` passes through `#tag1`, which must not cost the video a
      // `tag1` it already had.
      final droppedTags = removedHashtags.intersection(captionTags);
      captionTags = captionTags
          .difference(droppedTags)
          .union(addedHashtags.difference(state.tags));
      requestedTags = HashtagExtractor.normalizeHashtags(
        state.tags.difference(droppedTags).union(addedHashtags),
      ).toSet();
    }

    // Keep every existing tag the creator retained, even on legacy videos
    // above the limit. Only additions need room, and never at the cost of
    // another tag. A tag the video was published with can come back above the
    // limit, so retyping one in the caption keeps it (#11635); those go first,
    // so a new tag never takes the place of one the video had.
    final existingTags = HashtagExtractor.normalizeHashtags(state.tags).toSet();
    final allTags = requestedTags.intersection(existingTags);
    final stickerCredits = state.stickerCredits;
    final stickerTags = stickerCredits.hashtags;
    final publishedTags = state.publishedTags;
    final addedTags = requestedTags.difference(existingTags);
    for (final tag in [
      ...addedTags.where(publishedTags.contains),
      ...addedTags.where((tag) => !publishedTags.contains(tag)),
    ]) {
      if (HashtagExtractor.isWithinCountLimit({
        ...stickerTags,
        ...allTags,
        tag,
      }, publishedTags: publishedTags)) {
        allTags.add(tag);
      }
    }

    final effectiveTags = stickerTags.isEmpty
        ? allTags
        : stickerCredits.hashtagsWith(allTags);
    final totalBytes = metadataUtf8ByteLength(
      title: cleanedTitle,
      description: cleanedDescription,
      tags: effectiveTags,
    );

    return (
      title: cleanedTitle,
      description: cleanedDescription,
      tags: allTags,
      captionTags: captionTags.intersection(allTags),
      totalBytes: totalBytes,
    );
  }

  /// Returns whether applying [title], [description], and/or [tags] stays
  /// within [VideoEditorConstants.maxMetadataBytes], using the same trimming
  /// and hashtag-extraction rules as [updateMetadata].
  bool fitsMetadataLimit({
    String? title,
    String? description,
    Set<String>? tags,
  }) =>
      _resolveMetadata(
        title: title,
        description: description,
        tags: tags,
      ).totalBytes <=
      VideoEditorConstants.maxMetadataBytes;

  /// Update video metadata (title, description, tags).
  ///
  /// Keeps state synchronized with the visible inputs while validating the
  /// 64KB combined UTF-8 byte budget. When the budget is exceeded,
  /// [VideoEditorProviderState.metadataLimitReached] is set to `true` (which
  /// disables publishing/updating and shows the warning banner). Local drafts
  /// (both autosave and explicit [saveAsDraft]) intentionally retain the
  /// in-progress text so users do not lose work before trimming it back under
  /// 64KB; restoring a draft recomputes the same 64KB bound and keeps publish
  /// blocked until shortened.
  ///
  /// Automatically extracts hashtags from title and description.
  /// A hashtag is detected when followed by a non-alphanumeric character
  /// or at end of string (e.g., "#hot ", "#hot", "text #hot.").
  void updateMetadata({String? title, String? description, Set<String>? tags}) {
    Log.debug(
      '📝 Updated video metadata',
      name: 'VideoEditorNotifier',
      category: .video,
    );

    final resolved = _resolveMetadata(
      title: title,
      description: description,
      tags: tags,
    );
    final limitReached =
        resolved.totalBytes > VideoEditorConstants.maxMetadataBytes;

    if (limitReached) {
      Log.warning(
        '⚠️ Metadata exceeds 64KB limit (${resolved.totalBytes} bytes)',
        name: 'VideoEditorNotifier',
        category: .video,
      );
    }

    state = state.copyWith(
      title: resolved.title,
      description: resolved.description,
      tags: resolved.tags,
      captionTags: resolved.captionTags,
      seriesTags: state.seriesTags.intersection(resolved.tags),
      metadataLimitReached: limitReached,
      captionMentions: pruneCaptionMentions(
        state.captionMentions,
        resolved.description,
      ),
    );

    triggerAutosave();
  }

  /// Set video expiration time option.
  void setExpiration(VideoMetadataExpiration expiration) {
    Log.debug(
      '⏰ Set expiration: ${expiration.name}',
      name: 'VideoEditorNotifier',
      category: .video,
    );
    state = state.copyWith(expiration: expiration);
    triggerAutosave();
  }

  /// A local draft cannot also ask for a scheduled delivery.
  void setLocalOnly({required bool value}) {
    if (state.localOnly == value || state.isPosting || state.isSavingDraft) {
      return;
    }
    if (value && !state.canChooseAudience) return;
    state = state.copyWith(localOnly: value, clearScheduledAt: value);
    triggerAutosave();
  }

  /// Set when the post should go live; null posts it right away (#3538).
  void setScheduledAt(DateTime? scheduledAt) {
    if (state.localOnly) return;
    Log.debug(
      '📅 Set scheduled time: ${scheduledAt?.toIso8601String() ?? 'now'}',
      name: 'VideoEditorNotifier',
      category: .video,
    );
    state = scheduledAt == null
        ? state.copyWith(clearScheduledAt: true)
        : state.copyWith(scheduledAt: scheduledAt.toUtc());
    triggerAutosave();
  }

  /// Set the series the post is published into; null publishes it on its
  /// own (#8105).
  void setSeriesSelection(VideoSeriesSelection? selection) {
    if (state.seriesSelection == selection) return;
    state = state.copyWith(
      seriesSelection: selection,
      clearSeriesSelection: selection == null,
    );
    triggerAutosave();
  }

  /// Posts into [selection], as picked on the Series field, and fills in the
  /// tags its creator set on the series for every new episode. The creator
  /// can still add or remove any of them.
  ///
  /// The tags the previous pick filled in go first, so switching series does
  /// not leave the other series' tags behind. The creator's own tags stay,
  /// including one they typed as a hashtag after the series filled it in.
  ///
  /// Which tags a series filled in is not saved with a draft, so a restored
  /// draft's tags all count as the creator's own: switching series after
  /// reopening one keeps the first series' tags, as it does for a draft the
  /// Library added to a series.
  Future<void> pickSeries(VideoSeriesSelection? selection) async {
    if (state.seriesSelection == selection) return;
    final pick = ++_seriesPickGeneration;
    final filled = state.inheritedOnlyTags;
    setSeriesSelection(selection);
    // Tags kept from the caption now belong to the creator, even if the
    // next pick has no defaults or its lookup is still pending.
    if (state.seriesTags.isNotEmpty) {
      state = state.copyWith(seriesTags: const {});
    }
    if (filled.isNotEmpty) {
      updateMetadata(tags: state.tags.difference(filled));
    }

    final readTags = ref.read(seriesTagsForPostProvider);
    final seriesTags = switch (selection) {
      null => const <String>[],
      NewVideoSeries(:final tags) => tags,
      final ExistingVideoSeries series =>
        await readTags?.call(series) ?? const <String>[],
    };
    // Another pick, even of the same series, or a closed editor wins over a
    // slow read.
    if (!ref.mounted ||
        pick != _seriesPickGeneration ||
        state.seriesSelection != selection ||
        seriesTags.isEmpty) {
      return;
    }
    final before = state.tags;
    updateMetadata(tags: {...before, ...seriesTags});
    state = state.copyWith(seriesTags: state.tags.difference(before));
  }

  /// Set NIP-32 content warning labels for the current video.
  void setContentWarnings(Set<ContentLabel> labels) {
    state = state.copyWith(contentWarnings: Set<ContentLabel>.of(labels));
    triggerAutosave();
  }

  /// Measures the published video being edited for rapid flashing beyond
  /// WCAG 2.3.1 before allowing its flashing-lights warning to be removed.
  ///
  /// Stores the completed measurement in [VideoEditorProviderState.publishedFlashCheck]
  /// so subsequent toggles and the save step reuse it. Returns `null` when
  /// [isCancelled] turns true or the notifier is disposed while it runs.
  /// Throws when the video has no playable URL or the check cannot run.
  Future<ClipFlashCheck?> checkPublishedVideoFlashes({
    bool Function()? isCancelled,
  }) async {
    final existing = state.publishedFlashCheck;
    if (existing != null && existing.isCurrent) return existing;

    final videoId = state.publishedVideoId;
    final videoUrl = state.publishedVideoUrl;
    if (videoUrl == null || videoUrl.isEmpty) {
      throw StateError('Published video has no URL for flash check');
    }

    final service = ref.read(flashCheckServiceProvider);
    bool cancelled() =>
        !ref.mounted ||
        state.publishedVideoId != videoId ||
        state.publishedVideoUrl != videoUrl ||
        (isCancelled?.call() ?? false);
    final result = await service.checkPublishedVideo(
      videoUrl: videoUrl,
      cacheKey: videoId,
      isCancelled: cancelled,
    );
    if (result == null || cancelled()) return null;
    state = state.copyWith(publishedFlashCheck: result);
    return result;
  }

  /// Set whether this post publishes its original audio as a reusable sound.
  void setAllowAudioReuse(bool allowAudioReuse) {
    if (state.allowAudioReuse == allowAudioReuse) return;
    state = state.copyWith(allowAudioReuse: allowAudioReuse);
    triggerAutosave();
  }

  /// Set whether others may add this post to their clips.
  void setAllowVideoReuse(bool allowVideoReuse) {
    if (state.allowVideoReuse == allowVideoReuse) return;
    state = state.copyWith(allowVideoReuse: allowVideoReuse);
    triggerAutosave();
  }

  /// Update durable public credit for audio shared with the current post.
  void setAudioShareAttribution(AudioShareAttribution? attribution) {
    if (state.audioShareAttribution == attribution) return;
    state = state.copyWith(
      audioShareAttribution: attribution,
      clearAudioShareAttribution: attribution == null,
    );
    triggerAutosave();
  }

  /// Set whether a video reply should also be eligible for normal feed display.
  void setShareReplyToFeed(bool shareReplyToFeed) {
    if (state.shareReplyToFeed == shareReplyToFeed) return;
    state = state.copyWith(shareReplyToFeed: shareReplyToFeed);
    triggerAutosave();
  }

  // === COLLABORATORS & INSPIRED BY ===

  /// Add a collaborator pubkey to the video.
  ///
  /// Enforces a maximum of [VideoEditorConstants.maxCollaborators]
  /// collaborators.
  /// Silently ignores duplicates.
  void addCollaborator(String pubkey) {
    if (state.collaboratorPubkeys.length >=
        VideoEditorConstants.maxCollaborators) {
      return;
    }
    if (state.collaboratorPubkeys.contains(pubkey)) return;
    state = state.copyWith(
      collaboratorPubkeys: {...state.collaboratorPubkeys, pubkey},
    );
    triggerAutosave();
  }

  /// Remove a collaborator pubkey from the video.
  void removeCollaborator(String pubkey) {
    state = state.copyWith(
      collaboratorPubkeys: state.collaboratorPubkeys
          .where((p) => p != pubkey)
          .toSet(),
    );
    triggerAutosave();
  }

  /// Set the "Inspired By" reference to a specific video (a-tag).
  void setInspiredByVideo(InspiredByInfo info) {
    state = state.copyWith(inspiredByVideo: info, clearInspiredByNpub: true);
    triggerAutosave();
  }

  /// Set the "Inspired By" reference to a person (NIP-27 npub in content).
  void setInspiredByPeople(List<String> npubs) {
    final deduped = <String>[];
    for (final npub in npubs) {
      final trimmed = npub.trim();
      if (trimmed.isNotEmpty && !deduped.contains(trimmed)) {
        deduped.add(trimmed);
      }
    }
    state = state.copyWith(
      inspiredByNpubs: deduped,
      clearInspiredByNpub: deduped.isEmpty,
      clearInspiredByVideo: true,
    );
    triggerAutosave();
  }

  /// Record an account picked from the caption's mention autocomplete.
  ///
  /// Appends rather than replaces: mentioning the same person twice in one
  /// caption is legitimate, and the publisher matches each binding to its own
  /// occurrence. Stale entries are pruned when the caption text next changes.
  void recordCaptionMention(CaptionMention mention) {
    if (state.captionMentions.contains(mention)) return;
    state = state.copyWith(
      captionMentions: [...state.captionMentions, mention],
    );
    triggerAutosave();
  }

  /// Clear all "Inspired By" attribution.
  void clearInspiredBy() {
    state = state.copyWith(
      clearInspiredByVideo: true,
      clearInspiredByNpub: true,
    );
    triggerAutosave();
  }

  // === SOUND MANAGEMENT ===

  /// Select a sound for the video.
  ///
  /// This updates the editor's local state. The sound is persisted
  /// in drafts and used for audio playback during editing.
  void selectSound(AudioEvent? sound) {
    if (sound == state.selectedSound) return;

    state = state.copyWith(
      selectedSound: sound,
      clearSelectedSound: sound == null,
      muteClipsForSelectedSound: false,
      clearAudioShareAttribution: true,
    );
    invalidateFinalRenderedClip();
    triggerAutosave();
  }

  /// Select the sound the camera plays while it records.
  ///
  /// The clips are recorded against it, so they are muted before the editor
  /// opens. The editor starts with the sound as a track on its timeline.
  void selectRecorderAudioTrack(AudioEvent? sound) {
    if (sound == state.selectedSound &&
        state.muteClipsForSelectedSound == (sound != null)) {
      return;
    }

    state = state.copyWith(
      selectedSound: sound,
      clearSelectedSound: sound == null,
      muteClipsForSelectedSound: sound != null,
      clearAudioShareAttribution: true,
    );
    invalidateFinalRenderedClip();
    triggerAutosave();
  }

  /// Clear the currently selected sound.
  void clearSound() {
    state = state.copyWith(
      clearSelectedSound: true,
      clearAudioShareAttribution: true,
    );
    invalidateFinalRenderedClip();
    triggerAutosave();
  }

  /// Update the start offset of the currently selected sound.
  void updateSoundStartOffset(Duration offset) {
    if (state.selectedSound != null &&
        offset != state.selectedSound?.startOffset) {
      state = state.copyWith(
        selectedSound: state.selectedSound!.copyWith(startOffset: offset),
      );
      invalidateFinalRenderedClip();
      triggerAutosave();
    }
  }

  /// Builds a [DivineVideoDraft] from the current clips, rendered clip and
  /// metadata.
  ///
  /// Carries the selected sound
  /// ([VideoEditorProviderState.playedSelectedSound], or outside autosave the
  /// first attributable editor audio track) for the publisher to add an
  /// `["e", ..., "audio"]` tag. Also auto-populates
  /// [DivineVideoDraft.inspiredByVideo] from the sound's
  /// [AudioEvent.sourceVideoReference] if not already set, falling back to a
  /// single imported clip source when every provenance-bearing clip agrees.
  ///
  /// [forPublish] carries the render approved for the current post, including
  /// one with still stickers or without a look. A draft saved for later renders
  /// them again.
  DivineVideoDraft getActiveDraft({
    bool isAutosave = false,
    bool forPublish = false,
    String? draftId,
  }) {
    // Read selected sound from local state. The recorder flow sets
    // [selectedSound]; the editor's "add music" flow instead appends reused
    // sounds as timeline tracks, so fall back to the first attributable track
    // for the publish draft. Skipped for autosave to keep draft round-trips
    // from re-seeding an editor track as the recorder's selected sound.
    //
    // Only a single post carries these credits: a series works them out per
    // episode, and a video that is only saved is never published.
    final isSinglePost =
        !_clipManager.postsAsSeries && _clipManager.seriesVideoEdit == null;
    final creditedSound =
        state.playedSelectedSound ??
        (isAutosave || !isSinglePost
            ? null
            : _attributionSoundFromEditorTracks());

    // Auto-populate inspired-by from selected sound's source video.
    // Sound wins because the existing audio attribution flow already exposes
    // that credit in metadata and publish tags.
    var inspiredByVideo = state.inspiredByVideo;
    if (isSinglePost &&
        inspiredByVideo == null &&
        creditedSound?.sourceVideoReference != null) {
      inspiredByVideo = InspiredByInfo(
        addressableId: creditedSound!.sourceVideoReference!,
        relayUrl: creditedSound.sourceVideoRelay,
      );
    }
    // A series derives clip inspiration per episode after cutting. Saving
    // it here would make it indistinguishable from an explicit choice.
    if (isSinglePost) {
      inspiredByVideo ??= _attributionSourceFromClips();
    }
    final keepRender = forPublish || !state.hasRenderFallback;

    final id =
        draftId ??
        (isAutosave ? VideoEditorConstants.autoSaveId : this.draftId);
    return DivineVideoDraft.create(
      id: id,
      sourceDraftId: _clipManager.postsAsSeries && _parkedSeries?.id == id
          ? _parkedSeries?.sourceId
          : null,
      clips: _clips,
      title: state.title,
      description: state.description,
      hashtags: state.tags,
      allowAudioReuse: state.offersAudioReuse,
      allowVideoReuse: state.offersVideoReuse,
      audioShareAttribution: state.audioShareAttribution,
      expireTime: state.expiration.value,
      scheduledAt: state.scheduledAt,
      localOnly: state.localOnly,
      collabRoomId: ref.read(collabRoomPostProvider),
      selectedApproach: 'video',
      editorStateHistory: state.editorStateHistory,
      editorEditingParameters: state.editorEditingParameters?.toMap(),
      collaboratorPubkeys: state.collaboratorPubkeys,
      inspiredByVideo: inspiredByVideo,
      inspiredByNpubs: state.inspiredByNpubs,
      ideasTranscript: state.ideasTranscript,
      captionMentions: state.captionMentions,
      // Always the timeline's own credits, never a remembered set: a credit is
      // a factual claim about footage that is *in* this video, and drafts
      // persist each clip's credits on the clip itself. Falling back to the
      // restored draft's credits when the timeline has none would re-publish a
      // credit — and notify its creator — for a reused clip the user deleted.
      clipSourceCredits: clipSourceCredits,
      // An autosave keeps a song deleted in the timeline, so undoing the
      // deletion after a restore brings it back.
      selectedSound: isAutosave ? state.selectedSound : creditedSound,
      contentWarning: ContentLabel.toCsv(state.contentWarnings),
      finalRenderedClip: keepRender ? state.finalRenderedClip : null,
      proofManifestJson: keepRender ? state.proofManifestJson : null,
      // Prefer the persisted cover so the selection survives a re-render that
      // resets finalRenderedClip's thumbnail to its default frame. When no
      // cover was picked, fall back to the rendered clip's own cover so the
      // drafts-list / profile-grid thumbnail keeps showing after the clip is
      // later invalidated and cleared (see #5181).
      thumbnailTimestamp:
          state.thumbnailTimestamp ??
          state.finalRenderedClip?.thumbnailTimestamp,
      customThumbnailPath:
          state.customThumbnailPath ?? state.finalRenderedClip?.thumbnailPath,
      videoReplyContext: ref.read(videoReplyContextProvider),
      challengeContext: _challengeContext,
      shareReplyToFeed: state.shareReplyToFeed,
      seriesSelection: state.seriesSelection,
      pendingSeries: state.pendingSeries,
      maxOutputDuration:
          _clipManager.postsAsSeries || _clipManager.seriesVideoEdit != null
          ? _clipManager.maxOutputDuration
          : null,
      seriesVideoEdit: _clipManager.seriesVideoEdit,
      seriesParts: _clipManager.postsAsSeries ? state.seriesParts : const {},
      seriesCuts: _clipManager.postsAsSeries
          ? _clipManager.seriesCuts
          : const [],
      seriesPartsPublished: _clipManager.postsAsSeries
          ? state.seriesPartsPublished
          : 0,
      seriesEpisodeNotAdded: _clipManager.postsAsSeries
          ? state.seriesEpisodeNotAdded
          : null,
      seriesCheckpoint: state.seriesCheckpoint,
      seriesPublishedUntil: _clipManager.postsAsSeries
          ? state.seriesPublishedUntilFor(_clips)
          : null,
    );
  }

  // === EDITOR STATE PERSISTENCE ===

  /// Update the editor state history for undo/redo functionality.
  ///
  /// This stores the serialized state history from ProImageEditor,
  /// allowing users to restore their editing progress when reopening a draft.
  void updateEditorStateHistory(Map<String, dynamic> stateHistory) {
    if (mapEquals(state.editorStateHistory, stateHistory)) return;

    Log.debug(
      '📜 Updated editor state history',
      name: 'VideoEditorNotifier',
      category: LogCategory.video,
    );
    invalidateFinalRenderedClip();
    state = state.copyWith(editorStateHistory: stateHistory);
    triggerAutosave();
  }

  /// Update the editor editing parameters (filters, drawings, etc.).
  ///
  /// This stores the serialized editing parameters from ProImageEditor,
  /// enabling restoration of all applied effects when reopening a draft.
  void updateEditorEditingParameters(CompleteParameters editingParameters) {
    // The editor shows these stickers moving and the looks on the video, so a
    // visit to it takes back the choice to render without.
    if (state.hasRenderFallback) {
      state = state.copyWith(stillStickers: const {}, leftOutLooks: const {});
      invalidateFinalRenderedClip();
    }
    final old = state.editorEditingParameters;
    if (old != null) {
      final diffs = old.diff(editingParameters);
      // `diff` compares the render-time `audioTracks` field, which is empty in
      // the editor's complete-callback parameters — it is only populated later
      // in `_buildRenderParameters`. Audio add/remove instead lives in the
      // `audio` meta key, so compare that too; otherwise a complete whose only
      // change is audio is invisible here and the snapshot (and the reuse
      // toggle / publish attribution that read it) go stale (#6057).
      final audioMetaChanged = !listEquals(
        storedAudioTracks(old.meta),
        storedAudioTracks(editingParameters.meta),
      );
      // Captions live in the `captions` meta key only (never in a diffed
      // field), so a captions-only change needs the same explicit compare.
      final captionMetaChanged =
          old.captionTrackFromMeta != editingParameters.captionTrackFromMeta;
      // Video effects live in the `effects` meta key only, like captions.
      final effectsMetaChanged = !listEquals(
        old.videoEffectEntriesFromCompleteMeta,
        editingParameters.videoEffectEntriesFromCompleteMeta,
      );
      if (diffs.isEmpty &&
          !audioMetaChanged &&
          !captionMetaChanged &&
          !effectsMetaChanged) {
        Log.debug(
          '🎨 Editor editing parameters unchanged - skipping update',
          name: 'VideoEditorNotifier',
          category: LogCategory.video,
        );
        return;
      }
      Log.debug(
        '🎨 Editor editing parameters changed: '
        '${[...diffs, if (audioMetaChanged) 'audioMeta', if (captionMetaChanged) 'captionMeta', if (effectsMetaChanged) 'effectsMeta'].join(", ")}',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
    } else {
      Log.debug(
        '🎨 Editor editing parameters set (was null)',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
    }
    invalidateFinalRenderedClip();
    state = state.copyWith(editorEditingParameters: editingParameters);
    triggerAutosave();
  }

  // === DRAFT PERSISTENCE ===

  /// Set the draft ID for saving/loading.
  ///
  /// Associates this editing session with a persistent draft for auto-save.
  void setDraftId(String id) {
    Log.debug(
      '💾 Set draft ID: $id',
      name: 'VideoEditorNotifier',
      category: .video,
    );
    draftId = id;
    state = state.copyWith(
      isAutosavedDraft: id == VideoEditorConstants.autoSaveId,
    );
  }

  /// Seed state from an already-published [VideoEvent] for editing.
  ///
  /// Autosave is suppressed (and remains suppressed for the lifetime of this
  /// notifier) so that no draft is written while editing an already-published
  /// event. Must be called after the notifier is created (e.g. from a child
  /// widget's [State.initState]).
  void initFromPublishedVideo(VideoEvent video) {
    _suppressAutosave = true;
    state = editorStateFromPublishedVideo(video);
  }

  /// Together uses the existing room or publish draft for recovery. Keep the
  /// single editor autosave available for the user's own unfinished work.
  bool get _isCollabRoomSession =>
      (ref.read(collabRoomPartProvider)?.isActive ?? false) ||
      ref.read(collabRoomPostProvider) != null;

  /// Trigger autosave with debounce to prevent excessive saves.
  ///
  /// Can be called from other providers (e.g., ClipManager) to trigger
  /// autosave after changes. Uses debouncing to batch rapid changes.
  void triggerAutosave() {
    if (_seriesHandoffSession == _autosaveSession ||
        _suppressAutosave ||
        _isCollabRoomSession) {
      return;
    }
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(_autosaveDebounce, () {
      if (!ref.mounted) return;
      Log.debug(
        '💾 Triggering autosave',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
      runProviderDetached(
        autosaveChanges(),
        'autosave debounced editor changes',
        logName: 'VideoEditorNotifier',
      );
    });
  }

  /// Immediately persist a debounced autosave that has not fired yet.
  ///
  /// Returns `false` when there is no pending autosave or the write fails.
  Future<bool> flushPendingAutosave() async {
    final timer = _autosaveTimer;
    if (timer == null || !timer.isActive) return false;

    timer.cancel();
    _autosaveTimer = null;
    return autosaveChanges();
  }

  /// Writes the autosave that is still due and waits for those under way, so
  /// the draft on disk holds every edit of the session.
  Future<void> settleAutosaves() async {
    await flushPendingAutosave();
    await Future.wait(_activeAutosaves.toList());
  }

  /// Automatically save the current video project state.
  ///
  /// This method is typically called periodically or on significant changes
  /// to prevent data loss. Unlike [saveAsDraft], autosave of an unsaved
  /// session uses the fixed [VideoEditorConstants.autoSaveId] to maintain a
  /// single recovery point.
  ///
  /// Saves run one at a time: called while one writes, this returns the save
  /// that starts after it (see [_runningAutosave]).
  Future<bool> autosaveChanges() {
    if (_seriesHandoffSession == _autosaveSession) return Future.value(false);
    final waiting = _waitingAutosave;
    if (waiting != null) return waiting;

    final running = _runningAutosave;
    if (running == null) return _trackAutosave(_startAutosave());

    final session = _autosaveSession;
    late final Future<bool> next;
    next = running
        // The running save reports its own failure; this one runs regardless.
        .then<void>((_) {}, onError: (Object _, StackTrace _) {})
        .then((_) {
          if (identical(_waitingAutosave, next)) _waitingAutosave = null;
          if (session != _autosaveSession || !ref.mounted) return false;
          return _startAutosave();
        });
    _waitingAutosave = next;
    return _trackAutosave(next);
  }

  Future<bool> _startAutosave() {
    late final Future<bool> operation;
    operation = _performAutosave().whenComplete(() {
      if (identical(_runningAutosave, operation)) _runningAutosave = null;
    });
    _runningAutosave = operation;
    return operation;
  }

  Future<bool> _trackAutosave(Future<bool> operation) {
    late final Future<void> completion;
    // Session-end cleanup Future.waits on these to learn only that the autosave
    // finished, not whether it succeeded. Swallow errors so a rejected autosave
    // future can't reject that wait and skip cleanup; the error is already
    // logged and surfaced to callers through [operation].
    completion = operation
        .then<void>((_) {}, onError: (Object _, StackTrace _) {})
        .whenComplete(() {
          _activeAutosaves.remove(completion);
        });
    _activeAutosaves.add(completion);
    return operation;
  }

  /// Registers the owner of abandoned reaction files before their working
  /// timeline is emptied. Later autosave changes must join or retry this write
  /// before updating the recovery row and its file references.
  Future<void> retainAbandonedReaction(Future<void> Function() retain) {
    _reactionRetentions[retain] = null;
    return _tryReactionRetention(retain);
  }

  Future<void> _tryReactionRetention(Future<void> Function() retain) =>
      _reactionRetentions[retain] ??= Future<void>.sync(retain).then<void>(
        (_) {
          unawaited(_reactionRetentions.remove(retain));
        },
        onError: (Object error, StackTrace stackTrace) {
          _reactionRetentions[retain] = null;
          Error.throwWithStackTrace(error, stackTrace);
        },
      );

  Future<void> _settleReactionRetentions() async {
    while (_reactionRetentions.isNotEmpty) {
      await Future.wait(
        _reactionRetentions.keys.toList().map(_tryReactionRetention),
      );
    }
  }

  Future<bool> _performAutosave() async {
    if (_isCollabRoomSession) return false;
    final session = _autosaveSession;

    try {
      if (_reactionRetentions.isNotEmpty) {
        await _settleReactionRetentions();
        if (session != _autosaveSession || !ref.mounted) return false;
      }
      final clipCount = _clips.length;
      final hasTitle = state.title.isNotEmpty;
      Log.info(
        '💾 Autosaving draft (clips: $clipCount, has title: $hasTitle)',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
      if (clipCount == 0) {
        await removeAutosavedDraft();
        if (session == _autosaveSession) _autosaveFailure = null;
        return false;
      }

      final draft = getActiveDraft(isAutosave: isAutosavedDraft);
      // Defer orphan cleanup: files this autosave drops may still be reachable
      // through the live undo/redo history (see [_deferredFileCleanup]).
      final db = ref.read(databaseProvider);
      _deferredCleanupDraftsDao = db.draftsDao;
      _deferredCleanupClipsDao = db.clipsDao;
      await _draftService.saveDraft(
        draft,
        deferOrphanCleanup: (paths) =>
            _deferredFileCleanup.addAll(paths.whereType<String>()),
        ownedFilesMemo: _ownedFilesMemo,
      );
      if (session == _autosaveSession) _autosaveFailure = null;
      if (ref.mounted &&
          draft.postsAsSeries &&
          draft.seriesSelection is ExistingVideoSeries) {
        ref
            .read(pendingRecordingSeriesProvider)
            .saved(_draftService.ownerPubkey, draft.id);
      }

      Log.info(
        '✅ Autosave completed - $clipCount clip(s), '
        'has title: ${state.title.isNotEmpty}',
        name: 'VideoEditorNotifier',
        category: .video,
      );

      return true;
    } catch (e, stackTrace) {
      if (session == _autosaveSession) {
        _autosaveFailure = AsyncError(e, stackTrace);
      }
      Log.error(
        '❌ Autosave failed: $e',
        name: 'VideoEditorNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Reap the clip/thumbnail files deferred during this session (see
  /// [_deferredFileCleanup]). Reached through [_startDeferredFileCleanup] at
  /// editor-session end ([reset]) and as a teardown safety net ([build]'s
  /// `onDispose`). The entry point waits for autosaves already in flight before
  /// this method takes and clears the current set, so their deferred paths join
  /// the same reap and a concurrent second call does not process the same batch.
  /// Each path still goes through the draft/library reference check, so anything
  /// a surviving draft (or the library) references is kept. Paths that could not
  /// be safely processed are restored to the set for a later cleanup attempt.
  ///
  /// Reach it through [_startDeferredFileCleanup] rather than calling it
  /// directly so test teardown can observe the operation.
  Future<void> _flushDeferredFileCleanup() async {
    if (_deferredFileCleanup.isEmpty) return;
    final draftsDao = _deferredCleanupDraftsDao;
    final clipsDao = _deferredCleanupClipsDao;
    if (draftsDao == null || clipsDao == null) return;

    final paths = _deferredFileCleanup.toList();
    _deferredFileCleanup.clear();
    try {
      final unprocessed = await FileCleanupService.deleteFilesIfUnreferenced(
        paths,
        draftsDao: draftsDao,
        clipsDao: clipsDao,
      );
      _deferredFileCleanup.addAll(unprocessed);
    } catch (error) {
      // Backstop for unexpected service failures: retaining already-deleted
      // paths is safe because the next pass skips files that no longer exist.
      _deferredFileCleanup.addAll(paths);
      Log.warning(
        '⚠️ Deferred file cleanup failed; paths retained: $error',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
    }
  }

  /// Starts a best-effort cleanup without blocking the editor lifecycle.
  ///
  /// The shared registry keeps this fire-and-forget in production while giving
  /// tests a completion boundary that also covers other editor background work.
  /// Cleanup waits for the autosaves active when it starts before it snapshots
  /// deferred paths, so those writes cannot miss the session-end reap.
  void _startDeferredFileCleanup() {
    final activeAutosaves = _activeAutosaves.toList();
    _editorBackgroundWork.track(
      Future.wait(activeAutosaves).then((_) => _flushDeferredFileCleanup()),
    );
  }

  /// Queue clip-owned files that became unreachable in the live editor state.
  ///
  /// The actual delete waits for [_flushDeferredFileCleanup] so undo/redo and
  /// the autosave row have time to stop referencing the old paths first.
  void deferFileCleanup(Iterable<String?> paths) {
    final validPaths = paths.whereType<String>().where(
      (path) => path.isNotEmpty,
    );
    final db = ref.read(databaseProvider);
    _deferredCleanupDraftsDao = db.draftsDao;
    _deferredCleanupClipsDao = db.clipsDao;
    _deferredFileCleanup.addAll(validPaths);
  }

  /// Test hook: the set of files awaiting cleanup or retry.
  @visibleForTesting
  Set<String> get deferredFileCleanupForTest => _deferredFileCleanup;

  /// Reserve the editor before copying to the gallery. Post and Save for
  /// Later must never write the same retry row concurrently.
  Future<DraftSaveOutcome> saveDraftForLater(
    Future<bool> Function() prepare,
  ) async {
    if (state.isSavingDraft || state.isPosting) {
      return DraftSaveOutcome.alreadyInProgress;
    }
    final session = _autosaveSession;
    state = state.copyWith(isSavingDraft: true);
    try {
      if (!await prepare() || !ref.mounted || _autosaveSession != session) {
        return DraftSaveOutcome.alreadyInProgress;
      }
    } finally {
      if (ref.mounted && _autosaveSession == session) {
        state = state.copyWith(isSavingDraft: false);
      }
    }
    final outcome = await saveAsDraft(enforceCreateNewDraft: true);
    if (outcome == DraftSaveOutcome.saved &&
        ref.mounted &&
        _autosaveSession == session) {
      _reportPostDetails(.saveDraft);
    }
    return outcome;
  }

  /// Save into the camera slot first. Even a write that outlives its timeout
  /// can then only update the same row. Never abandon the subsequent move.
  Future<DraftSaveOutcome> _keepSeriesForLater(
    DraftStorageService storage,
  ) async {
    final current = currentDraftGuard();
    final session = _autosaveSession;
    _autosaveTimer?.cancel();
    // Join the queue after any in-flight write, then prevent more autosaves
    // until the editor points at the named row instead of the camera slot.
    final staged = autosaveChanges();
    _seriesHandoffSession = session;
    try {
      if (!await staged.timeout(VideoEditorConstants.draftSaveTimeout) ||
          !current() ||
          !identical(storage, _draftService)) {
        return DraftSaveOutcome.failed;
      }
      final id = await storage.moveSeriesAutosaveToDraft(
        matches: (source) =>
            current() &&
            identical(storage, _draftService) &&
            source.pendingSeries == state.pendingSeries &&
            source.seriesSelection == state.seriesSelection &&
            source.seriesPartsPublished == state.seriesPartsPublished &&
            source.seriesEpisodeNotAdded == state.seriesEpisodeNotAdded &&
            listEquals(
              source.clips.map((clip) => clip.id).toList(),
              _clips.map((clip) => clip.id).toList(),
            ),
      );
      if (id == null || !current()) return DraftSaveOutcome.failed;
      _ownedFilesMemo.forget();
      setDraftId(id);
      return DraftSaveOutcome.saved;
    } finally {
      if (_seriesHandoffSession == session) _seriesHandoffSession = null;
    }
  }

  /// Save the current video project as a draft.
  ///
  /// Persists clips and metadata to local storage for later editing and returns
  /// a [DraftSaveOutcome] describing the result — [DraftSaveOutcome.saved],
  /// [DraftSaveOutcome.alreadyInProgress] (another save or a post was running,
  /// so this call was a no-op), [DraftSaveOutcome.timedOut] (the write exceeded
  /// [VideoEditorConstants.draftSaveTimeout]), or [DraftSaveOutcome.failed] (the
  /// write threw; the cause is logged and reported to Crashlytics).
  ///
  /// The write is bounded so a stalled save can't wedge the button. The
  /// autosave cleanup that follows is deliberately *not* bounded (see the call
  /// site): it must run to completion, so a stalled cleanup keeps the save in
  /// flight — and the button disabled — until it lands.
  Future<DraftSaveOutcome> saveAsDraft({
    bool enforceCreateNewDraft = false,
  }) async {
    if (state.isSavingDraft ||
        state.isPosting ||
        _seriesHandoffSession == _autosaveSession) {
      return DraftSaveOutcome.alreadyInProgress;
    }

    final keepAutosave = _isCollabRoomSession;
    state = state.copyWith(isSavingDraft: true);

    // A named series owns its publication progress even before episode one.
    // Save for Later must never fork it or delete an unrelated camera slot.
    final originalId = this.draftId;
    final series = _clipManager.postsAsSeries && !keepAutosave;
    // A local save must replace a named draft. Forking it would leave the
    // previous row eligible for posting and sharing until autosave runs.
    final updatingLocal =
        state.localOnly && originalId != VideoEditorConstants.autoSaveId;
    final draftId = enforceCreateNewDraft && !series && !updatingLocal
        ? 'draft_${DateTime.now().microsecondsSinceEpoch}'
        : originalId;

    Log.info(
      '💾 Saving draft: $draftId',
      name: 'VideoEditorNotifier',
      category: .video,
    );

    try {
      if (updatingLocal) {
        // Don't let a write started before the audience changed win the race.
        final current = currentDraftGuard();
        _autosaveTimer?.cancel();
        await Future.wait(_activeAutosaves.toList());
        if (!current()) return DraftSaveOutcome.alreadyInProgress;
      }
      // Written outside the autosave memo: the next autosave reads the row.
      _ownedFilesMemo.forget();
      final storage = _draftService;
      if (series &&
          enforceCreateNewDraft &&
          originalId == VideoEditorConstants.autoSaveId) {
        return await _keepSeriesForLater(storage);
      }
      final draft = getActiveDraft(draftId: draftId);
      await storage
          .saveDraft(draft)
          .timeout(VideoEditorConstants.draftSaveTimeout);
      if (ref.mounted &&
          draft.postsAsSeries &&
          draft.seriesSelection is ExistingVideoSeries) {
        ref
            .read(pendingRecordingSeriesProvider)
            .saved(storage.ownerPubkey, originalId);
      }

      // Drop the now-redundant autosave recovery point. This must run to
      // completion — never timed out or fire-and-forget: the delete targets the
      // fixed `draft_autosave` id, so an abandoned one that resolved later would
      // wipe the recovery point of whatever editor session is active by then,
      // corrupting that session. Blocking here (the button stays disabled until
      // it lands) is the safe trade-off; only the write above needs a timeout.
      if (!keepAutosave && !series && !updatingLocal) {
        // An autosave finishing after the delete would write the video back,
        // and so would a render, which autosaves when it is done.
        final session = _autosaveSession;
        _autosaveTimer?.cancel();
        _renderGeneration++;
        await Future.wait(_activeAutosaves.toList());
        if (session == _autosaveSession) await removeAutosavedDraft();
      }

      Log.info(
        '✅ Draft saved successfully: $draftId',
        name: 'VideoEditorNotifier',
        category: .video,
      );
      return DraftSaveOutcome.saved;
    } on TimeoutException catch (e, stackTrace) {
      // Slow/wedged local storage is an environmental failure, not a bug — log
      // it for the unified log export but keep it out of Crashlytics.
      Log.error(
        '❌ Draft save timed out after '
        '${VideoEditorConstants.draftSaveTimeout.inSeconds}s: $draftId',
        name: 'VideoEditorNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
      return DraftSaveOutcome.timedOut;
    } catch (e, stackTrace) {
      // An unexpected write failure: origin/main always saves, so this is a real
      // defect. Report it so the actual cause stops hiding behind a generic
      // "Failed to save" snackbar.
      Log.error(
        '❌ Failed to save draft: $e',
        name: 'VideoEditorNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
      unawaited(
        ref
            .read(crashReportingServiceProvider)
            .recordError(
              e,
              stackTrace,
              reason: 'VideoEditorNotifier.saveAsDraft',
            ),
      );
      return DraftSaveOutcome.failed;
    } finally {
      // Always clear the flag — a timed-out or failed save must re-enable the
      // save button. Guard against a dispose that races the timeout.
      if (ref.mounted) {
        state = state.copyWith(isSavingDraft: false);
      }
    }
  }

  /// Restore a draft from local storage.
  ///
  /// Loads clips and metadata from the specified draft. If [draftId] is null,
  /// restores from [VideoEditorConstants.autoSaveId] to recover an autosaved
  /// session.
  /// Invalid clips (missing video files) are automatically filtered out,
  /// and missing thumbnails are regenerated.
  ///
  /// Returns `true` if the draft was restored successfully with at least
  /// one clip, `false` if the draft was not found or had no valid clips.
  Future<bool> restoreDraft([String? draftId]) async {
    draftId ??= VideoEditorConstants.autoSaveId;
    Log.info(
      '🎬 Restoring draft: $draftId',
      name: 'VideoEditorNotifier',
      category: LogCategory.video,
    );

    final draft = await _draftService.getDraftById(draftId);
    InterruptedRenderMonitor.noteEditorPhase('draftLoaded');
    if (draft == null) {
      Log.warning(
        '⚠️ Draft not found or has no valid clips: $draftId',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
      return false;
    }

    final recovered = draft.postsAsSeries
        ? ref
              .read(pendingRecordingSeriesProvider)
              .recover(
                owner: _draftService.ownerPubkey,
                draftId: draft.id,
                firstClipId: draft.clips.firstOrNull?.id,
                selection: draft.seriesSelection,
              )
        : null;
    final isParkedSeries =
        draft.postsAsSeries &&
        draft.id.startsWith('${VideoEditorConstants.publishPrefixId}_');
    if (isParkedSeries &&
        await _draftService.draftExists(
          seriesPartDraftId(draft.id, draft.seriesPartsPublished),
        )) {
      return false;
    }
    _parkedSeries = isParkedSeries
        ? (id: draft.id, sourceId: draft.sourceDraftId)
        : null;
    _challengeContext = draft.challengeContext;
    ref.read(collabRoomPostProvider.notifier).set(draft.collabRoomId);
    // The draft's own reply target wins over whatever the provider holds, so a
    // reopened reply still publishes into its thread and an unrelated draft
    // never picks up the context of a reply the user abandoned.
    final replyContextNotifier = ref.read(videoReplyContextProvider.notifier);
    final replyContext = draft.videoReplyContext;
    if (replyContext != null) {
      replyContextNotifier.set(replyContext);
    } else {
      replyContextNotifier.clear();
    }

    // Drop clips whose source video file is gone. A draft can outlive its
    // media: a clip removed mid-session has its file deleted by
    // FileCleanupService, yet the draft's persisted undo history can still
    // carry it. Restoring such a clip hands a dead path to the native player,
    // which fails the whole composition (COMPOSITION_ERROR) and freezes the
    // editor — so an orphaned clip must never re-enter the timeline.
    // Stop-motion clips are salvaged per still instead: unreadable frames
    // are dropped and the clip survives while one readable still remains.
    final restorableClips = [
      for (final clip in draft.clips)
        if (clip.isStopMotion)
          ?StopMotionFrameOps.sanitizedClip(clip)
        else if (clip.hasResolvableVideoFile)
          clip,
    ];
    if (restorableClips.length != draft.clips.length) {
      Log.warning(
        '⚠️ Dropped ${draft.clips.length - restorableClips.length} clip(s) '
        'with missing source files while restoring draft: $draftId',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
    }

    // Regenerate missing thumbnails
    final clipsWithThumbnails = <DivineVideoClip>[];
    for (final clip in restorableClips) {
      final thumbnailPath = clip.thumbnailPath;
      final thumbnailExists =
          thumbnailPath != null && File(thumbnailPath).existsSync();

      if (thumbnailExists) {
        clipsWithThumbnails.add(clip);
        continue;
      }

      // Stop-motion clips have no video to extract from; their first still is
      // already a usable thumbnail image. Repair from it instead of reaching
      // for requireVideo, which throws on a frames-only clip.
      if (clip.isStopMotion) {
        final frames = clip.stopMotionFrames;
        final firstFramePath = frames != null && frames.isNotEmpty
            ? frames.first.path
            : null;
        clipsWithThumbnails.add(
          firstFramePath != null
              ? clip.copyWith(thumbnailPath: firstFramePath)
              : clip,
        );
        continue;
      }

      Log.info(
        '🖼️ Regenerating thumbnail for clip ${clip.id}',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );

      final videoPath = clip.requireVideo.file!.path;
      final result = await VideoThumbnailService.extractThumbnail(
        videoPath: videoPath,
        targetTimestamp: clip.thumbnailTimestamp,
      );
      if (result != null) {
        clipsWithThumbnails.add(clip.copyWith(thumbnailPath: result.path));
      } else {
        Log.warning(
          '⚠️ Failed to regenerate thumbnail for clip ${clip.id}',
          name: 'VideoEditorNotifier',
          category: LogCategory.video,
        );
        // Keep clip even without thumbnail
        clipsWithThumbnails.add(clip);
      }
    }

    // Validate finalRenderedClip - only restore a current render whose file
    // still exists
    DivineVideoClip? validFinalRenderedClip;
    final finalClip = draft.finalRenderedClip;
    if (finalClip != null) {
      if (draft.hasStaleFinalRender) {
        Log.info(
          '⚠️ Final rendered clip is from an older renderer, will re-render',
          name: 'VideoEditorNotifier',
          category: LogCategory.video,
        );
      } else if (draft.postsAsSeries &&
          !listEquals(draft.clips, restorableClips)) {
        Log.info(
          'Series timeline changed during restore, will re-render',
          name: 'VideoEditorNotifier',
          category: LogCategory.video,
        );
      } else if (finalClip.hasResolvableVideoFile) {
        validFinalRenderedClip = finalClip;
        Log.info(
          '✅ Restored final rendered clip',
          name: 'VideoEditorNotifier',
          category: LogCategory.video,
        );
      } else {
        Log.info(
          '⚠️ Final rendered clip file missing, will re-render',
          name: 'VideoEditorNotifier',
          category: LogCategory.video,
        );
      }
    }

    // A saved publish time that has since come too close is dropped rather
    // than restored: the picker could not have chosen it now either.
    final savedScheduledAt = draft.scheduledAt;
    final restoredScheduledAt =
        savedScheduledAt != null &&
            ScheduleTimePolicy.validate(
                  savedScheduledAt.toLocal(),
                  DateTime.now(),
                ) ==
                ScheduleTimeValidation.ok
        ? savedScheduledAt
        : null;
    final resumePosition = draft.seriesResumePosition;
    final restoredTags = HashtagExtractor.normalizeVideoHashtags(
      draft.hashtags,
    ).toSet();

    // VideoEditorProviderState.copyWith recomputes metadataLimitReached from
    // the restored title, description, tags, and sticker credits together.
    state = state.copyWith(
      title: draft.title,
      description: draft.description,
      tags: restoredTags,
      // A draft does not keep which tags its caption added; a tag the caption
      // names counts as one, as for a published video.
      captionTags: restoredTags.intersection(
        captionHashtags(title: draft.title, description: draft.description),
      ),
      // Nor which tags its series filled in; they stay as the creator's own.
      seriesTags: const {},
      allowAudioReuse: draft.allowAudioReuse,
      allowVideoReuse: draft.allowVideoReuse,
      audioShareAttribution: draft.audioShareAttribution,
      shareReplyToFeed: draft.shareReplyToFeed,
      expiration: VideoMetadataExpiration.fromDuration(draft.expireTime),
      localOnly: draft.isLocalOnly || draft.postsPrivately,
      scheduledAt: restoredScheduledAt,
      clearScheduledAt:
          draft.isLocalOnly ||
          draft.postsPrivately ||
          restoredScheduledAt == null,
      seriesSelection: recovered ?? draft.seriesSelection,
      clearSeriesSelection: recovered == null && draft.seriesSelection == null,
      pendingSeries: draft.pendingSeries,
      clearPendingSeries: draft.pendingSeries == null,
      editorStateHistory: draft.editorStateHistory,
      editorEditingParameters: completeParametersFromDraftMap(
        draft.editorEditingParameters,
      ),
      collaboratorPubkeys: withoutPublicIdentifier(
        draft.collaboratorPubkeys,
        ref.read(authServiceProvider).currentPublicKeyHex ?? '',
      ),
      inspiredByVideo: draft.inspiredByVideo,
      clearInspiredByVideo: draft.inspiredByVideo == null,
      inspiredByNpubs: draft.inspiredByNpubs,
      ideasTranscript: draft.ideasTranscript,
      captionMentions: draft.captionMentions,
      selectedSound: draft.selectedSound,
      muteClipsForSelectedSound: false,
      contentWarnings: draft.contentWarnings,
      finalRenderedClip: validFinalRenderedClip,
      clearFinalRenderedClip: validFinalRenderedClip == null,
      thumbnailTimestamp: draft.thumbnailTimestamp,
      clearThumbnailTimestamp: draft.thumbnailTimestamp == null,
      customThumbnailPath: draft.customThumbnailPath,
      clearCustomThumbnailPath: draft.customThumbnailPath == null,
      seriesParts: draft.seriesParts,
      // Parts already out stay out: posting the draft again goes on after them.
      seriesPartsPublished: draft.seriesPartsPublished,
      seriesEpisodeNotAdded: draft.seriesEpisodeNotAdded,
      clearSeriesEpisodeNotAdded: draft.seriesEpisodeNotAdded == null,
      seriesOriginalClips: resumePosition == null ? const [] : draft.clips,
      seriesCheckpoint: draft.seriesProgress,
      seriesPublishedUntil: resumePosition,
      clearSeriesPublishedUntil: resumePosition == null,
    );

    // Restoring is read-only: don't autosave here. An autosave would bump the
    // draft's lastModified (reordering it to the top of the drafts list as if
    // freshly saved) and invalidate/delete the finalRenderedClip we just
    // restored above — mutating a draft the user only opened to view (#5956).
    // A 60s draft reopens with its minute, so the editor renders all of it
    // and the post goes out as a series again. A published series reopens as
    // the one video it is made into.
    _clipManager
      ..setSeriesVideoEdit(draft.seriesVideoEdit)
      ..setMaxOutputDuration(
        draft.maxOutputDuration ?? VideoEditorConstants.maxDuration,
      )
      ..replaceClips(clipsWithThumbnails, autosave: false)
      ..setSeriesCuts(draft.seriesCuts, autosave: false);
    if (clipsWithThumbnails.isEmpty) {
      Log.warning(
        '⚠️ Draft restored with no clips',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
      return false;
    }

    // Matching the recorder's aspect ratio to the restored clips (so the user
    // can't mix ratios) is owned by the recorder View after restoreDraft()
    // returns — see video_recorder_screen.dart. A Notifier must not dispatch
    // into VideoRecorderBloc.
    Log.info(
      '✅ Draft loaded with ${clipsWithThumbnails.length} clip(s)',
      name: 'VideoEditorNotifier',
      category: LogCategory.video,
    );
    return true;
  }

  /// Keeps the autosaved session as a new regular draft, so a session that
  /// replaces the autosave does not lose it to the Drafts tab.
  ///
  /// First persists a debounced autosave that has not fired yet and waits for
  /// autosaves in flight, so the copy is the session as last edited. Copies
  /// only an edited autosave holding clips. The copy gets a fresh id and shares the
  /// autosave's files; it keeps the challenge and post time, because this is
  /// the same session moving to the Drafts tab rather than a duplicate
  /// project.
  ///
  /// [retainUneditedClips] can preserve Library footage before the caller
  /// clears an autosave that needs no named draft. [isCurrent] lets the
  /// caller invalidate the operation when the active account changes.
  ///
  /// Returns the id of the draft it wrote, or `null` when it wrote no named
  /// draft. A caller that then gives up before replacing the autosave
  /// passes that id to [discardKeptDraft], or the session is listed twice.
  ///
  /// Throws:
  ///
  /// * [AutosaveSessionChangedException] if the session ends, or [isCurrent]
  ///   turns false, while it is being kept.
  /// * whatever the draft store throws; nothing is deleted, so the autosave
  ///   is still there.
  Future<String?> keepAutosaveAsDraft({
    Future<void> Function(List<DivineVideoClip>)? retainUneditedClips,
    bool Function()? isCurrent,
  }) => _keepAutosaveAsDraft(
    retainUneditedClips: retainUneditedClips,
    isCurrent: isCurrent,
  );

  /// A reply or challenge cannot restore a series. Keep it in Drafts before
  /// the camera can overwrite its autosave or discard it on Back.
  Future<void> keepSeriesBeforeSingleVideo() async {
    final current = currentDraftGuard();
    final storage = _draftService;
    bool sameSession() => current() && identical(storage, _draftService);
    final kept = await _keepAutosaveAsDraft(
      seriesOnly: true,
      isCurrent: sameSession,
    );
    if (!sameSession()) throw const AutosaveSessionChangedException();
    if (kept != null) _ownedFilesMemo.forget();
  }

  Future<String?> _keepAutosaveAsDraft({
    Future<void> Function(List<DivineVideoClip>)? retainUneditedClips,
    bool Function()? isCurrent,
    bool seriesOnly = false,
  }) async {
    final draftService = _draftService;
    final session = _autosaveSession;
    // Without a series there is nothing to keep, so a failed autosave of the
    // session must not hold up the camera.
    final mustKeep = !seriesOnly || _clipManager.postsAsSeries;
    void checkOwner() {
      if (!ref.mounted ||
          session != _autosaveSession ||
          isCurrent?.call() == false) {
        throw const AutosaveSessionChangedException();
      }
    }

    if (mustKeep && _reactionRetentions.isNotEmpty) {
      await _settleReactionRetentions();
    }
    checkOwner();
    Future<bool>? pendingSave() => _autosaveTimer?.isActive ?? false
        ? flushPendingAutosave()
        : _waitingAutosave ?? _runningAutosave;

    var pending = pendingSave();
    if (pending == null && _autosaveFailure != null) {
      // A later attempt to keep the draft retries the edits still in memory.
      pending = autosaveChanges();
    }
    while (pending != null) {
      await pending;
      checkOwner();
      pending = pendingSave();
    }
    if (_autosaveFailure case final failure? when mustKeep) {
      Error.throwWithStackTrace(failure.error, failure.stackTrace);
    }

    if (seriesOnly) return draftService.moveSeriesAutosaveToDraft();
    final hasAutosave = await draftService.draftExists(
      VideoEditorConstants.autoSaveId,
    );
    checkOwner();
    if (!hasAutosave) {
      return null;
    }
    final autosave = await draftService.getDraftById(
      VideoEditorConstants.autoSaveId,
    );
    checkOwner();
    if (autosave == null) return null;
    if (!autosave.hasBeenEdited) {
      if (retainUneditedClips != null && autosave.clips.isNotEmpty) {
        await retainUneditedClips(autosave.clips);
        checkOwner();
      }
      return null;
    }
    final kept = autosave.duplicate().copyWith(
      // Keeping a session moves the same project out of the autosave slot.
      seriesSelection: autosave.seriesSelection,
      pendingSeries: autosave.pendingSeries,
      seriesPartsPublished: autosave.seriesPartsPublished,
      seriesCheckpoint: autosave.seriesCheckpoint,
      seriesPublishedUntil: autosave.seriesPublishedUntil,
      seriesEpisodeNotAdded: autosave.seriesEpisodeNotAdded,
      challengeContext: autosave.challengeContext,
      scheduledAt: autosave.scheduledAt,
      skipUpdateLastModified: true,
    );
    await draftService.saveDraft(kept);
    checkOwner();
    Log.info(
      'Kept the autosaved session as draft ${kept.id} before it was replaced',
      name: 'VideoEditorNotifier',
      category: .video,
    );
    return kept.id;
  }

  /// Deletes the draft [keepAutosaveAsDraft] wrote as [draftId], for a caller
  /// that gave up while the autosave still holds the session.
  ///
  /// File-safe: the autosave still names every file the copy shares, so the
  /// store's reference check keeps them. Logs a failure instead of throwing;
  /// the worst case is the session listed twice, as before the cleanup.
  Future<void> discardKeptDraft(String draftId) async {
    try {
      await _draftService.deleteDraft(draftId);
      Log.info(
        'Discarded kept draft $draftId: the session it copied stays autosaved',
        name: 'VideoEditorNotifier',
        category: .video,
      );
    } catch (e, stackTrace) {
      Log.warning(
        'Could not discard kept draft $draftId: $e',
        name: 'VideoEditorNotifier',
        category: .video,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Delete the autosaved draft from local storage.
  ///
  /// Called when the user explicitly discards the autosaved session or
  /// after successfully publishing a video.
  Future<void> removeAutosavedDraft() async {
    try {
      if (!ref.mounted) return;
      final draftService = _draftService;
      final session = _autosaveSession;
      if (_reactionRetentions.isNotEmpty) await _settleReactionRetentions();
      if (!ref.mounted || session != _autosaveSession) return;
      if (!await draftService.deleteAutosavedDraft()) return;
      if (session == _autosaveSession) _ownedFilesMemo.forget();
      Log.debug(
        '🗑️ Deleted autosaved draft',
        name: 'VideoEditorNotifier',
        category: .video,
      );
    } catch (e) {
      Log.warning(
        '⚠️ Failed to delete autosaved draft: $e',
        name: 'VideoEditorNotifier',
        category: .video,
      );
    }
  }

  /// Sets the title or description of a later part of a 60s recording.
  ///
  /// [index] counts from zero and must be past the first part, whose text is
  /// the post's own ([updateMetadata]). Each later part keeps its own text.
  void updateSeriesPart(int index, {String? title, String? description}) {
    assert(index > 0, 'The first part uses updateMetadata');
    final current = state.seriesParts[index] ?? const VideoSeriesPartDetails();
    final next = current.copyWith(
      title: title?.trim(),
      description: description?.trim(),
    );
    if (next == current) return;
    state = state.copyWith(seriesParts: {...state.seriesParts, index: next});
    triggerAutosave();
  }

  /// Counts what [merged] shows of episodes already out as posted, like the
  /// clips [from] it renders into one.
  ///
  /// Returns false, changing nothing, when that cannot be told: the merge has
  /// to be dropped, or it would post footage again.
  bool keepSeriesProgressOfMerge(
    DivineVideoClip merged,
    List<DivineVideoClip> from,
  ) {
    if (state.seriesCheckpoint.isEmpty) return true;
    final checkpoint = state.seriesCheckpoint.withMerged(
      merged,
      // The timeline the merge rendered.
      VideoEditorMergeService.withoutFlashTransitions(from),
    );
    if (checkpoint == null) return false;
    state = state.copyWith(seriesCheckpoint: checkpoint);
    return true;
  }

  /// Sets the cover of a later part of a 60s recording to the frame at
  /// [timestamp] in the whole rendered video.
  void updateSeriesPartCover(int index, Duration timestamp) {
    assert(index > 0, 'The first part uses updateCover');
    final current = state.seriesParts[index] ?? const VideoSeriesPartDetails();
    state = state.copyWith(
      seriesParts: {
        ...state.seriesParts,
        index: current.copyWith(coverTimestamp: timestamp),
      },
    );
    runProviderDetached(
      autosaveChanges(),
      'autosave the updated series part cover',
      logName: 'VideoEditorNotifier',
    );
  }

  // === RENDERING & PUBLISHING ===

  /// Update the selected cover for the rendered clip.
  ///
  /// Records [thumbnailTimestamp] on the state as well as the clip so the
  /// chosen cover survives a later re-render (which rebuilds the clip with its
  /// default thumbnail) and reaches publishing via [getActiveDraft].
  void updateCover({
    required String thumbnailPath,
    required Duration thumbnailTimestamp,
  }) {
    final finalRenderedClip = state.finalRenderedClip;
    if (finalRenderedClip == null) {
      Log.warning(
        '⚠️ Cannot update thumbnail - final clip not found',
        name: 'VideoEditorNotifier',
        category: .video,
      );
      return;
    }
    state = state.copyWith(
      thumbnailTimestamp: thumbnailTimestamp,
      customThumbnailPath: thumbnailPath,
      finalRenderedClip: finalRenderedClip.copyWith(
        thumbnailPath: thumbnailPath,
        thumbnailTimestamp: thumbnailTimestamp,
      ),
    );
    Log.debug(
      '🖼️  Updated cover thumbnail',
      name: 'VideoEditorNotifier',
      category: .video,
    );
    runProviderDetached(
      autosaveChanges(),
      'autosave the updated cover thumbnail',
      logName: 'VideoEditorNotifier',
    );
  }

  /// Lets the cover follow the video to its new shape after a switch between
  /// square and 9:16.
  ///
  /// The picked cover image was cut from a render of the old shape, so it is
  /// dropped; the moment it was picked at stays, and the next render takes
  /// its cover there (see [startRenderVideo]).
  void releaseCoverImageForNewShape() {
    if (state.customThumbnailPath == null) return;
    state = state.copyWith(clearCustomThumbnailPath: true);
    Log.debug(
      '🖼️  Cover image dropped: the video changed shape',
      name: 'VideoEditorNotifier',
      category: .video,
    );
  }

  /// Set the processing state.
  ///
  /// Use this to mark that video processing has started before calling
  /// [startRenderVideo], or to reset the state after processing completes.
  void setProcessing(bool isProcessing) {
    if (state.isProcessing == isProcessing) return;
    state = state.copyWith(isProcessing: isProcessing);
  }

  /// Render all clips into final video and prepare for publishing.
  ///
  /// Combines all clips, applies audio settings, and creates the final
  /// rendered clip for publishing.
  Future<void> startRenderVideo() {
    _finalRenderAwaited = true;
    if (state.finalRenderedClip != null) {
      setProcessing(false);
      // A render restored from a draft may predate the flash check.
      _startFlashCheck();
      return Future<void>.value();
    }

    Log.info(
      '🎬 Starting final video render',
      name: 'VideoEditorNotifier',
      category: .video,
    );
    // Clear any prior failure explicitly: setProcessing is a no-op when
    // isProcessing is already true (e.g. set by the editor before navigation).
    state = state.copyWith(
      isProcessing: true,
      renderFailed: false,
      c2paSigningFailed: false,
    );

    final generation = ++_renderGeneration;
    late final Future<void> renderFuture;
    renderFuture = _runRenderVideo(generation).whenComplete(() {
      if (identical(_activeRenderFuture, renderFuture)) {
        _activeRenderFuture = null;
      }
    });
    _activeRenderFuture = renderFuture;
    return renderFuture;
  }

  /// Renders the video again with the still image of the animated stickers
  /// that did not download, as the user chose.
  Future<void> renderWithStillStickers() {
    state = state.copyWith(
      stillStickers: {
        ...state.stillStickers,
        for (final sticker in state.unavailableStickers) ?sticker.assetPath,
      },
    );
    return startRenderVideo();
  }

  /// Renders the video again without the looks that did not download, as the
  /// user chose.
  Future<void> renderWithoutLooks() {
    state = state.copyWith(
      leftOutLooks: {...state.leftOutLooks, ...state.unavailableLooks},
    );
    return startRenderVideo();
  }

  Future<void> _runRenderVideo(int generation) async {
    // Capture the monitor and render inputs up front: a final render can settle
    // well after the user backs out (dispose cancels via cancelRenderVideo, but
    // the future still completes), by which point this notifier may be disposed
    // and `ref.read` would throw — the captured instance stays valid. The trace
    // is operation-scoped: this render owns its VideoGenerationTrace, so an
    // overlapping render gets its own trace instead of stopping or
    // re-attributing this one, and start stays fire-and-forget so render
    // dispatch is synchronous (the overlapping-render test relies on that).
    final performance = ref.read(performanceMonitoringServiceProvider);
    final clipManager = ref.read(clipManagerProvider.notifier);
    final clips = _clips;
    final trace = VideoGenerationTrace(
      performance,
      clipCount: clips.length,
      aspectRatio: clips.isEmpty ? null : clips.first.targetAspectRatio.name,
    );
    final editRevision = _editRevision;
    final stillStickers = state.stillStickers;
    final leftOutLooks = state.leftOutLooks;
    final editorStateHistory = state.editorStateHistory;
    final renderDraftId = draftId;
    final maxOutputDuration = clipManager.maxOutputDuration;
    // Take the cover at the same moment as the other export inputs.
    final coverTimestamp = state.customThumbnailPath == null
        ? state.thumbnailTimestamp
        : null;

    try {
      final renderParameters = withoutLooks(
        _buildRenderParameters(),
        leftOutLooks,
      );
      trace.recordFeatures(
        () => VideoGenerationFeatures.of(
          clips: clips,
          parameters: renderParameters,
        ),
      );

      // Only wait for preparation when there is a pending key or a still
      // fallback to paint. Other renders are dispatched synchronously.
      final renderClips = clips.any((clip) => clip.hasPendingCaptureChromaKey)
          ? await trace.time(
              .chromaBake,
              () => bakePendingCapturedChromaKeys(
                clips,
                clipManager.bakeCapturedChromaKey,
              ),
            )
          : clips;
      final parameters = stillStickers.isEmpty
          ? renderParameters
          : await withStillStickerParameters(renderParameters, stillStickers);
      // Back during preparation can cancel before there is a native task.
      if (generation != _renderGeneration || !ref.mounted) {
        trace.tagOutcome(.incomplete);
        return;
      }
      final result = await VideoEditorRenderService.renderVideoToClip(
        clips: renderClips,
        parameters: parameters,
        editorStateHistory: editorStateHistory,
        taskId: renderDraftId,
        // A 60s recording renders its whole minute; publishing cuts it into
        // parts.
        maxOutputDuration: maxOutputDuration,
        coverTimestamp: coverTimestamp,
        recorder: trace,
      );

      // A newer render was started or the user cancelled while this one was
      // running — tag this render's own trace so the console can exclude
      // non-completing renders from the generation-time distribution.
      if (generation != _renderGeneration) {
        trace.tagOutcome(.incomplete);
        return;
      }

      final (finalRenderedClip, proofManifestJson) = result;

      // The edit changed while this render ran, for example a take's proof
      // landed or an effect it draws was withdrawn, so its video is out of date.
      // It is left to finish rather than cancelled because cancelling does not
      // stop its signing step, and two renders would then sign the same
      // recordings at once. Tagged stale, not success: the user waits for this
      // render and the next one.
      final drawsWithdrawnEffect = finalRenderedClip.bakedRemoteEffects
          .intersection(withdrawnEffectsOf(parameters))
          .isNotEmpty;
      if (editRevision != _editRevision || drawsWithdrawnEffect) {
        trace.tagOutcome(.stale);
        Log.info(
          '🔄 Edit changed during the render, rendering again',
          name: 'VideoEditorNotifier',
          category: .video,
        );
        _deleteRenderedClipFiles(finalRenderedClip);
        if (_finalRenderAwaited) {
          runProviderDetached(
            startRenderVideo(),
            'render the edit that changed during the render',
            logName: 'VideoEditorNotifier',
          );
        } else {
          state = state.copyWith(isProcessing: false);
        }
        return;
      }

      trace.tagOutcome(.success);
      Log.info(
        '✅ Video rendered successfully - duration: '
        '${finalRenderedClip.duration.inSeconds}s',
        name: 'VideoEditorNotifier',
        category: .video,
      );

      final signingConfigured =
          C2paSigningService.isSigningConfigured || kForceC2paPromptInDebug;
      final c2paSigningFailed = c2paSigningFailedFor(
        signingConfigured: signingConfigured,
        proofManifestJson: proofManifestJson,
      );
      Log.debug(
        '🔐 C2PA prompt gate — configured: $signingConfigured, '
        'hasProof: ${proofManifestJson != null}, failed: $c2paSigningFailed',
        name: 'VideoEditorNotifier',
        category: .video,
      );

      state = state.copyWith(
        isProcessing: false,
        renderFailed: false,
        c2paSigningFailed: c2paSigningFailed,
        finalRenderedClip: finalRenderedClip,
        proofManifestJson: proofManifestJson,
      );
      _startFlashCheck();
      await autosaveChanges();
    } on VideoRenderFailedException catch (error) {
      // A newer render owns the processing flag now — leave it alone.
      if (generation != _renderGeneration) {
        trace.tagOutcome(.incomplete);
        return;
      }
      // A cancel without a generation bump is teardown cancelling in-flight
      // native tasks, not a render that could not produce a video — it belongs
      // in the same bucket as a superseded render. The retry affordance still
      // comes up, since the export genuinely did not finish.
      trace.tagOutcome(
        error.reason == VideoRenderFailureReason.canceled
            ? .incomplete
            : .failed,
        failureReason: error.traceValue,
      );
      Log.warning(
        '⚠️ Video render produced no video: ${error.traceValue}',
        name: 'VideoEditorNotifier',
        category: .video,
      );
      state = state.copyWith(
        isProcessing: false,
        renderFailed: true,
        renderFailureReason: error.reason,
        unavailableStickers: error is StickersUnavailableException
            ? error.stickers
            : const [],
        unavailableLooks: error is LooksUnavailableException
            ? error.tableHashes
            : const {},
      );
    } catch (error, stackTrace) {
      // A newer render owns the processing flag now — leave it alone.
      if (generation != _renderGeneration) {
        trace.tagOutcome(.incomplete);
        return;
      }
      trace.tagOutcome(
        .error,
        failureReason: error.runtimeType.toString(),
      );
      // Surface the failure (e.g. a hung/failed C2PA proof step) as an error +
      // retry so the user can restart the render instead of being stuck on the
      // processing overlay (#6058).
      Log.error(
        '❌ Video render failed',
        name: 'VideoEditorNotifier',
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
      state = state.copyWith(isProcessing: false, renderFailed: true);
    } finally {
      // This render owns its trace, so it reports it unconditionally. The
      // stop is fire-and-forget, so its platform round-trip does not gate the
      // render's completion.
      trace.finish();
    }
  }

  /// Whether a rendered clip lacks a usable content credential in a build where
  /// signing is configured.
  ///
  /// The only signal available here is [proofManifestJson], which
  /// [NativeProofModeService.proofFile] returns null (or without a
  /// `c2paManifestId`) for *both* a genuine C2PA signing failure *and* the case
  /// where signing succeeded but the ProofMode manifest could not be generated
  /// or read. This helper deliberately treats that whole set as "provenance
  /// could not be confirmed" rather than trying to distinguish the two — the
  /// recovery is identical (re-sign or post as-is), and a re-sign re-runs the
  /// proof step regardless. So a true result means "no confirmable
  /// content-credential manifest", not strictly "signing threw".
  ///
  /// [signingConfigured] is [C2paSigningService.isSigningConfigured]; passed in
  /// so the decision is pure and testable. Returns false whenever signing isn't
  /// configured (CI / unconfigured builds), so those never prompt, and for a
  /// video left unsigned on purpose because its footage has no camera proof.
  @visibleForTesting
  static bool c2paSigningFailedFor({
    required bool signingConfigured,
    required String? proofManifestJson,
  }) {
    if (!signingConfigured) return false;
    if (proofManifestJson == null || proofManifestJson.isEmpty) return true;
    try {
      final decoded = jsonDecode(proofManifestJson);
      if (decoded is! Map<String, dynamic>) return true;
      final proof = NativeProofData.fromJson(decoded);
      // Footage without a camera proof is never signed; retrying cannot
      // change that, so there is nothing to prompt about.
      if (proof.unattestedSources) return false;
      final manifestId = proof.c2paManifestId;
      return manifestId == null || manifestId.isEmpty;
    } catch (_) {
      return true;
    }
  }

  /// Clears the pending C2PA-missing prompt, or the no-token notice, once the
  /// user has decided to post without a content credential (#6058).
  void acknowledgeC2paSigningFailure() {
    if (!state.c2paSigningFailed) return;
    state = state.copyWith(c2paSigningFailed: false);
  }

  /// Re-attempts C2PA signing on the already-rendered clip without re-encoding
  /// the video — the render succeeded, only the content credential failed
  /// (#6058). Falls back to a full render if there is no rendered clip.
  Future<void> retryC2paSigning() {
    // The failure that raised the prompt is usually a trust-anchor fetch that
    // timed out against a cold server. Clear its failed memo before either the
    // full-render fallback (e.g. a replacement render without a clip yet) or
    // the in-place re-proof path.
    C2paSigningService.forgetFailedSourceChecks();

    final clip = state.finalRenderedClip;
    // No rendered clip to re-sign (defensive: the prompt that calls this only
    // appears once a clip exists, or a late clip proof cleared the render) —
    // fall back to a full render.
    if (clip == null) return startRenderVideo();

    state = state.copyWith(isProcessing: true, c2paSigningFailed: false);

    final generation = ++_renderGeneration;
    late final Future<void> future;
    future = _runReproof(generation, clip).whenComplete(() {
      if (identical(_activeRenderFuture, future)) {
        _activeRenderFuture = null;
      }
    });
    _activeRenderFuture = future;
    return future;
  }

  Future<void> _runReproof(int generation, DivineVideoClip clip) async {
    try {
      final refreshed = await VideoEditorRenderService.reproofRenderedClip(
        clip: clip,
        clips: _clips,
        editorStateHistory: state.editorStateHistory,
        parameters: _buildRenderParameters(),
        maxOutputDuration: _clipManager.maxOutputDuration,
      );

      // A newer render/re-sign superseded this one — discard.
      if (generation != _renderGeneration) return;

      final proofManifestJson = refreshed ?? state.proofManifestJson;
      final signingConfigured =
          C2paSigningService.isSigningConfigured || kForceC2paPromptInDebug;
      state = state.copyWith(
        isProcessing: false,
        proofManifestJson: proofManifestJson,
        c2paSigningFailed: c2paSigningFailedFor(
          signingConfigured: signingConfigured,
          proofManifestJson: proofManifestJson,
        ),
      );
      await autosaveChanges();
    } catch (error, stackTrace) {
      if (generation != _renderGeneration) return;
      Log.error(
        '❌ C2PA re-sign failed',
        name: 'VideoEditorNotifier',
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
      // The re-sign itself errored — offer the prompt again.
      state = state.copyWith(isProcessing: false, c2paSigningFailed: true);
    }
  }

  /// Measures whether the final render flashes beyond WCAG 2.3.1 and keeps
  /// the result on it, so the creator sees the flashing lights warning it
  /// requires before posting.
  ///
  /// Runs in the background while the creator fills in the details, unless
  /// the render already carries a current check or is being measured. A
  /// newer render, an edit, a reset or disposal stops it. A failure is only
  /// logged: publishing measures a render that has no check.
  void _startFlashCheck() {
    if (!ref.mounted) return;
    final render = state.finalRenderedClip;
    final video = render?.video;
    if (render == null || video == null) return;
    // The check is for viewers of a post, which this never becomes.
    if (_clipManager.seriesVideoEdit != null) return;
    if (render.flashCheck?.isCurrent ?? false) return;
    if (identical(_flashCheckVideo, video)) return;

    final service = ref.read(flashCheckServiceProvider);
    bool isStale() =>
        !ref.mounted || !identical(state.finalRenderedClip?.video, video);
    late final Future<void> future;
    future = _runFlashCheck(service, video, isStale).whenComplete(() {
      if (identical(_flashCheck, future)) {
        _flashCheck = null;
        _flashCheckVideo = null;
      }
    });
    _flashCheck = future;
    _flashCheckVideo = video;
  }

  Future<void> _runFlashCheck(
    FlashCheckService service,
    EditorVideo video,
    bool Function() isStale,
  ) async {
    try {
      final check = await service.check(video, isCancelled: isStale);
      if (check == null || isStale()) return;
      final render = state.finalRenderedClip!;
      state = state.copyWith(
        finalRenderedClip: render.copyWith(flashCheck: check),
      );
    } catch (error, stackTrace) {
      Log.warning(
        '⚡ Flash check of the final render failed; publishing measures '
        'it again',
        name: 'VideoEditorNotifier',
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Cancel an ongoing video render operation.
  ///
  /// Called when the user leaves Post details, so a later change no longer
  /// renders again on its own.
  Future<void> cancelRenderVideo() {
    _finalRenderAwaited = false;
    return _cancelActiveRender();
  }

  Future<void> _cancelActiveRender() async {
    final generation = ++_renderGeneration;
    final activeRender = _activeRenderFuture;
    await VideoEditorRenderService.cancelTask(draftId);
    if (activeRender != null) {
      try {
        await activeRender;
      } catch (e) {
        Log.debug(
          'Render future completed after cancellation: $e',
          name: 'VideoEditorNotifier',
          category: LogCategory.video,
        );
      }
    }
    if (generation == _renderGeneration) {
      state = state.copyWith(
        isProcessing: false,
        renderFailed: false,
        c2paSigningFailed: false,
      );
    }
  }

  /// Waits until the current render has completed or cancellation teardown has
  /// unwound. Used by codec-heavy UI surfaces before rebuilding preview
  /// decoders.
  Future<void> waitForRenderIdle() async {
    final activeRender = _activeRenderFuture;
    if (activeRender == null) return;
    try {
      await activeRender;
    } catch (e) {
      Log.debug(
        'Render future completed while waiting for idle: $e',
        name: 'VideoEditorNotifier',
        category: LogCategory.video,
      );
    }
  }

  /// The notifier survives closing the editor. A late Post result must not
  /// change a different draft or a new session using the same autosave ID.
  bool Function() currentDraftGuard() {
    final session = _autosaveSession;
    final id = draftId;
    return () => ref.mounted && session == _autosaveSession && id == draftId;
  }

  /// Marks a post handoff as in flight so the button can show it.
  ///
  /// Set around the whole handoff by the caller, because the slow part — the
  /// gallery copy — runs before [postVideo]. Guarded the way
  /// [saveDraftForLater] guards its own flag: the handoff navigates away and
  /// can outlive this notifier.
  void setPosting({required bool value}) {
    if (!ref.mounted) return;
    state = state.copyWith(isPosting: value);
    // A take update during the handoff threw the render away and failed the
    // post; render again so the user can post once it is done.
    if (!value && state.finalRenderedClip == null && !state.isProcessing) {
      _renderAgainIfAwaited();
    }
  }

  /// Publish the video to the Nostr network.
  ///
  /// Requires [VideoEditorProviderState.finalRenderedClip] to be available.
  /// A new series the post asks for is created first, and the post then
  /// points at it, so a retry after it was created reuses it (#8105).
  ///
  /// Throws:
  ///
  /// * [StateError] if no rendered clip exists or the state is not
  ///   [VideoEditorProviderState.isValidToPostFor].
  /// * [VideoSeriesScheduledException] if a 60s recording has a post time.
  ///   Nothing was created or published.
  /// * [VideoSeriesPartTooShortException] if a 60s recording has a part below
  ///   [VideoEditorConstants.seriesMinPartDuration]. Nothing was created or
  ///   published.
  /// * [VideoSeriesNotCreatedException] if the new series was not created
  ///   and saved, or this editor was disposed meanwhile. Nothing was
  ///   published.
  Future<void> postVideo(BuildContext context) async {
    if (state.finalRenderedClip == null) {
      Log.error(
        '❌ Cannot post video: no final rendered clip available',
        name: 'VideoEditorNotifier',
        category: .video,
      );
      throw StateError('Cannot post video without a rendered clip');
    }
    final timeline = ref.read(clipManagerProvider);
    if (!state.isValidToPostFor(timeline)) {
      Log.error(
        '❌ Cannot post video: metadata invalid '
        '(title empty: ${state.title.isEmpty}, '
        'limit reached: ${state.metadataLimitReachedFor(timeline)})',
        name: 'VideoEditorNotifier',
        category: .video,
      );
      throw StateError('Cannot post video with invalid metadata');
    }

    // The user may have sat on the metadata screen past the earliest slot
    // they picked; move it to the next one rather than fail or post now.
    final scheduledAt = state.scheduledAt;
    if (scheduledAt != null) {
      final now = DateTime.now();
      if (ScheduleTimePolicy.validate(scheduledAt.toLocal(), now) ==
          ScheduleTimeValidation.tooSoon) {
        state = state.copyWith(
          scheduledAt: ScheduleTimePolicy.minScheduleTime(now).toUtc(),
        );
      }
    }

    final isCurrent = currentDraftGuard();
    await createRequestedSeries();
    if (!isCurrent()) return;
    // A flash check still running is waited for rather than run again by
    // publishing, which measures a render that has no check yet.
    if (_flashCheck case final flashCheck?) await flashCheck;
    if (!context.mounted || !isCurrent()) return;

    Log.info(
      '📤 Starting video publish',
      name: 'VideoEditorNotifier',
      category: .video,
    );

    final isMembershipRetryOnly =
        timeline.postsAsSeries &&
        state.seriesEpisodeNotAdded != null &&
        state.seriesPlanFor(timeline).windows.isEmpty;
    if (!isMembershipRetryOnly) {
      _reportPostDetails(.post);
    }
    final publish = ref.read(videoPublishProvider.notifier);
    if (!timeline.postsAsSeries) {
      await publish.publishVideo(context, getActiveDraft(forPublish: true));
      return;
    }

    // Finish earlier writes before the background publisher takes the
    // autosave slot or a parked row. A late autosave could otherwise
    // recreate a source the handoff just retired.
    final session = _autosaveSession;
    if (_seriesHandoffSession == session) return;
    final id = draftId;
    while (true) {
      final pending = _autosaveTimer?.isActive ?? false
          ? flushPendingAutosave()
          : _waitingAutosave ?? _runningAutosave;
      if (pending == null) break;
      await pending;
      if (!ref.mounted ||
          session != _autosaveSession ||
          !context.mounted ||
          draftId != id ||
          _seriesHandoffSession == session) {
        return;
      }
    }
    _seriesHandoffSession = session;
    try {
      await publish.publishVideo(context, getActiveDraft(forPublish: true));
    } finally {
      if (_seriesHandoffSession == session) _seriesHandoffSession = null;
    }
  }

  /// Creates the new series the post asks for, if any, then points the post
  /// and its autosave at it, so a retry after it was created reuses it
  /// (#8105). A 60s recording whose series the creator left alone asks for
  /// one named after its first part. A tap while it runs waits for the same
  /// creation. While series are off nothing is created: a single video goes
  /// out in no series, and publishing refuses a 60s recording.
  ///
  /// Throws:
  ///
  /// * [VideoSeriesScheduledException] if a 60s recording has a post time,
  ///   before anything is created.
  /// * [VideoSeriesPartTooShortException] if a 60s recording has a part below
  ///   [VideoEditorConstants.seriesMinPartDuration], before anything is
  ///   created.
  /// * [VideoSeriesNotCreatedException] if the series was not created
  ///   and saved, a 60s recording is a video reply or a challenge entry, or
  ///   this editor was disposed meanwhile.
  Future<void> createRequestedSeries() async {
    if (state.localOnly) return;
    final createSeries = ref.read(createSeriesForPublishProvider);
    // Null while series are off: a kept series is then not published.
    if (createSeries == null) return;
    final timeline = ref.read(clipManagerProvider);
    // A reply belongs to its thread and a challenge takes one video, so
    // neither can be a series.
    if (timeline.postsAsSeries &&
        (ref.read(videoReplyContextProvider) != null ||
            _challengeContext != null)) {
      throw const VideoSeriesNotCreatedException();
    }
    if (timeline.postsAsSeries && state.scheduledAt != null) {
      throw const VideoSeriesScheduledException();
    }
    if (timeline.postsAsSeries) {
      final source = state.copyWith(clearFinalRenderedClip: true);
      if (state
          .seriesPlanFor(timeline)
          .hasSliver(source.seriesPlanFor(timeline))) {
        throw const VideoSeriesPartTooShortException();
      }
    }
    // An untouched 60s recording still needs a series. Keep its coordinate
    // in the editor and autosave before handing the draft to the publisher,
    // so another tap after a failed handoff reuses the same series.
    var requested = state.seriesSelection;
    if (requested == null && timeline.postsAsSeries) {
      requested = NewVideoSeries.forRecording(
        state.title,
        untitled: currentAppL10n(ref.read(sharedPreferencesProvider))
            .videoSeriesNewSeries,
      );
    }
    // Creation already succeeded on the preceding tap. Retry only the
    // local write before handing the series to background publishing.
    if (timeline.postsAsSeries &&
        requested is ExistingVideoSeries &&
        _autosaveFailure != null &&
        !await autosaveChanges()) {
      throw _seriesNotSaved();
    }
    if (requested is! NewVideoSeries) return;
    if (state.metadataLimitReachedFor(timeline)) {
      throw const VideoSeriesNotCreatedException();
    }
    final isCurrent = currentDraftGuard();
    final selection = state.seriesSelection;
    Future<ExistingVideoSeries?> create(NewVideoSeries request) =>
        createSeriesAtSavedAddress(
          request: request,
          previous: state.pendingSeries,
          save: (attempt) async {
            if (!isCurrent()) return false;
            state = state.copyWith(pendingSeries: attempt);
            await autosaveChanges();
            // Only a 60s recording needs its draft saved to be posted.
            return isCurrent() &&
                (!timeline.postsAsSeries || _autosaveFailure == null);
          },
          createSeries: createSeries,
        );
    final created = timeline.postsAsSeries
        ? await ref
              .read(pendingRecordingSeriesProvider)
              .create(
                owner: _draftService.ownerPubkey,
                draftId: draftId,
                firstClipId: timeline.clips.firstOrNull?.id,
                automatic: state.seriesSelection == null,
                request: requested,
                createSeries: create,
              )
        : await (_seriesCreation ??= create(
            requested,
          ).whenComplete(() => _seriesCreation = null));
    if (created == null ||
        !isCurrent() ||
        state.seriesSelection != selection &&
            state.seriesSelection != created) {
      // Only a 60s recording gives up on its series over a failed save.
      throw created == null && isCurrent() && timeline.postsAsSeries
          ? _seriesNotSaved()
          : const VideoSeriesNotCreatedException();
    }
    state = state.copyWith(clearPendingSeries: true);
    setSeriesSelection(created);
    await flushPendingAutosave();
    if (timeline.postsAsSeries && _autosaveFailure != null) {
      throw _seriesNotSaved();
    }
  }

  // === PRIVATE HELPERS ===

  /// Reports which fields of the post details screen the creator set.
  ///
  /// Detached, so a failure here never holds back the post or the save.
  void _reportPostDetails(PostDetailsAction action) => runProviderDetached(
    Future.sync(
      () => ref
          .read(creationAnalyticsTrackerProvider)
          .postDetailsSubmitted(
            action: action,
            usage: postDetailsUsage(
              state,
              isReply: ref.read(videoReplyContextProvider) != null,
              isCollabRoomPost: ref.read(collabRoomPostProvider) != null,
              postsAsSeries: _clipManager.postsAsSeries,
              canPostIntoSeries: ref.read(canPostIntoSeriesProvider),
              audioReuseByDefault: ref
                  .read(audioSharingPreferenceServiceProvider)
                  .isAudioSharingEnabled,
              accountContentWarnings: ref
                  .read(accountLabelServiceProvider)
                  .defaultVideoLabels,
            ),
          ),
    ),
    'report the post details the creator set',
    logName: 'VideoEditorNotifier',
  );

  /// Why the series of a 60s recording is not ready: its draft could not be
  /// saved, or, without a failed save, the series was not created.
  VideoSeriesNotCreatedException _seriesNotSaved() =>
      VideoSeriesNotCreatedException(switch (_autosaveFailure?.error) {
        null => .notCreated,
        final error
            when isDiskFullFileSystemError(error) ||
                indicatesFullStorage(error) =>
          .storageFull,
        _ => .notSaved,
      });

  /// The reused sound to attribute when publishing a video assembled through
  /// the editor's "add music" flow, which appends sounds as timeline tracks
  /// rather than setting the recorder's
  /// [VideoEditorProviderState.selectedSound].
  ///
  /// Returns the first added track that references a real Nostr event — a
  /// published or imported Kind 1063 sound, or another video's original sound
  /// (`video_<eventId>`). Skips the video's own clip-anchored audio, which
  /// credits no other creator.
  AudioEvent? _attributionSoundFromEditorTracks() {
    if (isEditorHistoryBackAtStart(state.editorStateHistory)) return null;
    final tracks =
        state.editorEditingParameters?.audioTracksFromMeta ?? const [];
    for (final track in tracks) {
      if (track.isClipAnchoredOriginalSound) continue;
      if (track.attributionEventId != null) return track;
    }
    return null;
  }

  /// The imported clip source to credit when the timeline has exactly one
  /// attributable source. Clips without provenance are local/original material
  /// and do not conflict with the reused source; multiple reused sources do.
  InspiredByInfo? _attributionSourceFromClips() {
    final credits = clipSourceCredits
        .where((credit) => credit.hasAddressableSource)
        .toList();
    if (credits.length != 1) return null;
    return credits.single.inspiredByInfo;
  }

  /// The credits carried by the clips on the timeline, one per source.
  ///
  /// These are published automatically and are not editable in the post form.
  List<ClipSourceCredit> get clipSourceCredits =>
      DivineVideoClip.combinedSourceCredits(_clips);

  /// Build render parameters for video export.
  ///
  /// Combines editor editing parameters with the resolved audio tracks.
  /// Always returns a value: falls back to an empty [CompleteParameters]
  /// when nothing was configured, with audio tracks attached on top.
  CompleteParameters? _buildRenderParameters() {
    final soundTrack = state.selectedSound;

    final baseParams =
        state.editorEditingParameters ?? CompleteParameters.fromMap({});

    // Only these: a render follows Next, and the exported history can still
    // be a step behind it.
    final audioEvents = storedAudioTracks(baseParams.meta);
    final audioTracks = buildRenderAudioTracks(
      metaTracks: audioEvents,
      selectedSound: soundTrack,
      logName: 'VideoEditorNotifier',
    );

    // Surface the resolution result so a silent export (no audio) is
    // diagnosable from logs instead of failing quietly — the common cause is
    // an empty/unparsable `audio` meta key.
    Log.info(
      'Render audio: ${audioEvents?.length ?? 'no'} track(s) in meta, '
      '${audioTracks.length} resolved for muxing',
      name: 'VideoEditorNotifier',
      category: LogCategory.video,
    );

    return baseParams.copyWith(audioTracks: audioTracks);
  }
}
