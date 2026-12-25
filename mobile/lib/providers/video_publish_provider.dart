// ABOUTME: Riverpod provider for managing video publish screen state
// ABOUTME: Controls playback, mute state, and position tracking

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dm_repository/dm_repository.dart'
    show CollaboratorInviteRetrySummary;
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show NativeProofData;
import 'package:openvine/blocs/background_publish/background_publish_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/features/creation_analytics/creation_analytics_tracker.dart';
import 'package:openvine/features/post_publish/post_publish_experiment.dart';
import 'package:openvine/l10n/current_app_l10n.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/publish_error_kind_l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/add_yours_context_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/flash_check_provider.dart';
import 'package:openvine/providers/layer_rasterizer_provider.dart';
import 'package:openvine/providers/post_publish_providers.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/scheduled_posts_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/cawg_verifier_client.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:openvine/services/video_editor/captured_chroma_key_baker.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart';
import 'package:openvine/services/video_editor/sticker_frames.dart';
import 'package:openvine/services/video_editor/stop_motion_render_service.dart';
import 'package:openvine/services/video_editor/video_editor_render_service.dart';
import 'package:openvine/services/video_publish/draft_publish_metadata_guard.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/series_part_cutter.dart';
import 'package:openvine/services/video_publish/series_parts_publish.dart';
import 'package:openvine/services/video_publish/video_publish_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/animated_stickers_missing_sheet.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show CompleteParameters;
import 'package:pro_video_editor/pro_video_editor.dart'
    show RenderCanceledException;
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';

/// Provider for video publish screen state management.
final videoPublishProvider =
    NotifierProvider<VideoPublishNotifier, VideoPublishProviderState>(
      VideoPublishNotifier.new,
    );

({String path, VideoDetailRouteExtra extra}) videoReplyPublishDestinationFor(
  VideoReplyContext context,
) => (
  path: VideoDetailScreen.pathForId(
    context.rootAddressableId ?? context.rootEventId,
  ),
  extra: const VideoDetailRouteExtra(autoOpenComments: true),
);

@visibleForTesting
MentionResolutionService? createVideoPublishMentionResolutionService(
  ProfileRepository? profileRepository,
) {
  if (profileRepository == null) return null;
  return MentionResolutionService(profileRepository: profileRepository);
}

/// Manages video publish screen state including playback and position.
class VideoPublishNotifier extends Notifier<VideoPublishProviderState> {
  /// Source-draft ids with a publish currently in flight. Lives outside
  /// [state] because [clearAll] intentionally resets the state ~600ms
  /// after navigation while the publish future keeps running for 20s+;
  /// a state-based guard reopens in that window and admits duplicate
  /// publishes of the same draft (#6018).
  final Set<String> _inFlightSourceDraftIds = {};

  DraftStorageService get _draftService =>
      ref.read(draftStorageServiceProvider);
  CawgVerifierClient get _cawgVerifierClient =>
      ref.read(cawgVerifierClientProvider);

  @override
  VideoPublishProviderState build() {
    return const VideoPublishProviderState();
  }

  /// Social verification remains optional. Prefer OAuth when supported, then
  /// fall back to public proof so publish never depends on a single method.
  @visibleForTesting
  List<VerifierRequiredMethod> preferredSocialVerificationMethods({
    required bool supportsOAuth,
  }) {
    if (supportsOAuth) {
      return const <VerifierRequiredMethod>[
        VerifierRequiredMethod.oauth,
        VerifierRequiredMethod.publicProof,
      ];
    }

    return const <VerifierRequiredMethod>[VerifierRequiredMethod.publicProof];
  }

  /// Fetches optional verifier-issued identity metadata without blocking
  /// creator-binding-only publish.
  Future<VerifierClaimBundle?> fetchOptionalVerifiedIdentity(
    VerifierClaimRequest request,
  ) async {
    final bundle = await _cawgVerifierClient.verifyClaims(request);
    if (bundle != null) {
      return bundle;
    }

    Log.info(
      'Identity verifier unavailable, continuing without CAWG overlay',
      name: 'VideoPublishNotifier',
      category: LogCategory.video,
    );
    return null;
  }

  @visibleForTesting
  bool shouldAttachCreatorIdentityProof(String? proofManifestJson) {
    return !(_decodeProof(proofManifestJson)?.hasCreatorIdentityMetadata ??
        false);
  }

  /// [refreshed] saying why the video has no C2PA manifest as the render
  /// did, whose proof is [renderedProofJson].
  ///
  /// Refreshing never signs the video, so on its own it calls every unsigned
  /// video footage without a camera proof, one that was only offline while
  /// rendering included.
  static NativeProofData _withRenderedC2paOutcome(
    NativeProofData refreshed,
    String? renderedProofJson,
  ) {
    if (refreshed.c2paManifestId != null) return refreshed;
    final rendered = _decodeProof(renderedProofJson);
    return refreshed.withMissingC2paReason(
      rendered?.missingC2paReason ??
          NativeProofData.missingC2paReasonNotRecorded,
      unattestedSources: rendered?.unattestedSources ?? false,
    );
  }

  static NativeProofData? _decodeProof(String? json) {
    if (json == null || json.isEmpty) return null;
    try {
      final decoded = jsonDecode(json);
      return decoded is Map<String, dynamic>
          ? NativeProofData.fromJson(decoded)
          : null;
    } on Object {
      // A proof that does not parse says nothing about the render.
      return null;
    }
  }

  /// Whether this publish will be held rather than posted now.
  ///
  /// The hand-off is dispatched before its result is known, so the
  /// destination is decided here on the same rule the service applies: a
  /// time the relay would refuse as too close is posted immediately, and
  /// that post belongs on the profile like any other. Read from the
  /// repository rather than restated, so the two cannot drift.
  bool _willBeScheduled(DivineVideoDraft draft) {
    final scheduledAt = draft.scheduledAt;
    final repository = ref.read(scheduledPostsRepositoryProvider);
    if (scheduledAt == null || repository == null) return false;
    return scheduledAt.isAfter(
      DateTime.now().add(repository.config.directPublishLead),
    );
  }

  /// Creates the publish service with callbacks wired to this notifier.
  Future<VideoPublishService> _createPublishService({
    required OnProgressChanged onProgressChanged,
    required bool isCollabRoomPost,
  }) async {
    return VideoPublishService(
      rerenderDraft: DraftRenderParametersService(
        rasterizer: ref.read(layerRasterizerProvider),
        bakeCapturedChromaKey: ref
            .read(clipManagerProvider.notifier)
            .bakeCapturedChromaKey,
      ).renderDraft,
      checkFlashes: ref.read(flashCheckServiceProvider).measureDraft,
      uploadManager: ref.read(uploadManagerProvider),
      authService: ref.read(authServiceProvider),
      videoEventPublisher: ref.read(videoEventPublisherProvider),
      blossomService: ref.read(blossomUploadServiceProvider),
      draftService: _draftService,
      mentionResolutionService: createVideoPublishMentionResolutionService(
        ref.read(profileRepositoryProvider),
      ),
      collaboratorInviteService: CollaboratorInviteService(
        dmRepository: ref.read(dmRepositoryProvider),
        l10n: currentAppL10n(ref.read(sharedPreferencesProvider)),
      ),
      languagePreferenceService: ref.read(languagePreferenceServiceProvider),
      scheduledPostsRepository: ref.read(scheduledPostsRepositoryProvider),
      onCollabVideoPublished: isCollabRoomPost
          ? ref.read(collabRoomServiceProvider).markPosted
          : null,
      appendToSeries: ref.read(appendSeriesEpisodeProvider),
      cutSeriesPart: SeriesPartCutter(
        signing: (
          currentPubkey: () =>
              ref.read(authServiceProvider).currentPublicKeyHex,
          factory: ref.read(c2paCreatorBindingFactoryProvider),
        ),
      ).cut,
      performanceMonitor: ref.read(performanceMonitoringServiceProvider),
      isDmRestricted: () => ref.read(isDmRestrictedProvider),
      onProgressChanged: ({required String draftId, required double progress}) {
        setUploadProgress(draftId: draftId, progress: progress);
        onProgressChanged(draftId: draftId, progress: progress);
      },
    );
  }

  /// Resets all video-related providers.
  ///
  /// Clears recorder, editor, clip manager, and publish state.
  Future<void> clearAll({bool keepAutosavedDraft = false}) async {
    Log.debug(
      '🧹 Clearing all video providers',
      name: 'VideoPublishNotifier',
      category: LogCategory.video,
    );
    try {
      // The recorder bloc is screen-scoped; it resets to initial state when its
      // screen unmounts/remounts, so clearAll no longer resets it here (a
      // Notifier must not dispatch into VideoRecorderBloc).
      ref.read(videoReplyContextProvider.notifier).clear();
      // Like the reply context: publishing leaves with go(), so the camera's
      // pushed route never pops to clear it, and the next session would join.
      ref.read(addYoursContextProvider.notifier).clear();
      ref.read(collabRoomPostProvider.notifier).clear();
      reset();

      // The editor owns autosave deletion and starts deferred cleanup only
      // after that row is gone. Keeping the autosave here and deleting it after
      // reset would let cleanup permanently skip files the stale row protects.
      await Future.wait([
        ref.read(clipManagerProvider.notifier).clearSessionClips(),
        ref
            .read(videoEditorProvider.notifier)
            .reset(keepAutosavedDraft: keepAutosavedDraft),
      ]);
    } catch (error, stackTrace) {
      Log.error(
        '❌ Failed to clear video providers: $error',
        name: 'VideoPublishNotifier',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Resumes any pending publish drafts that were interrupted.
  ///
  /// Called on app startup to query only drafts with `publishing` or `failed`
  /// status and surface them to the user via [BackgroundPublishFailed].
  Future<void> resumePendingPublishes(BuildContext context) async {
    runDetached(
      _resumeCollabRoomNotifications(),
      'resume Together room notifications',
      logName: 'VideoPublishNotifier',
      category: LogCategory.video,
    );
    final List<DivineVideoDraft> pendingDrafts;
    try {
      pendingDrafts = await _draftService.getDraftsByPublishStatuses(const {
        PublishStatus.publishing,
        PublishStatus.failed,
      });
    } catch (e) {
      Log.error(
        '❌ Failed to load drafts for pending publish resume: $e',
        name: 'VideoPublishNotifier',
        category: LogCategory.video,
      );
      return;
    }
    if (!context.mounted) return;

    if (pendingDrafts.isEmpty) {
      Log.debug(
        '✅ No pending publish drafts found',
        name: 'VideoPublishNotifier',
        category: LogCategory.video,
      );
      return;
    }

    Log.info(
      '🔄 Found ${pendingDrafts.length} pending publish draft(s), resuming...',
      name: 'VideoPublishNotifier',
      category: LogCategory.video,
    );

    final backgroundPublishBloc = context.read<BackgroundPublishBloc>();
    final pendingSeries = {
      for (final draft in pendingDrafts)
        if (draft.postsAsSeries) draft.id: draft,
    };

    for (final draft in pendingDrafts) {
      if (isSeriesPartDraft(draft)) {
        try {
          final parentId = draft.sourceDraftId!;
          final parent =
              pendingSeries[parentId] ??
              await _draftService.getDraftById(parentId);
          // The next cut may already have reached a relay. Keep it for its
          // parent to retry, but surface only the parent in the publish UI.
          final isUnresolved =
              parent != null &&
              parent.postsAsSeries &&
              parent.seriesEpisodeNotAdded == null &&
              draft.id ==
                  seriesPartDraftId(parentId, parent.seriesPartsPublished);
          if (!isUnresolved) await _draftService.deleteDraft(draft.id);
        } on Object catch (error, stackTrace) {
          // A checkpointed child can outlive its cleanup. Retry that work
          // next launch without hiding the remaining uploads this time.
          Log.warning(
            'Deferring episode cleanup after a storage error',
            name: 'VideoPublishNotifier',
            category: LogCategory.video,
            error: error,
            stackTrace: stackTrace,
          );
        }
        continue;
      }

      // Check if video file still exists before attempting resume
      // Stop-motion drafts have no rendered video until publish, so there is
      // no file to verify here — skip the existence check for them.
      // The series publisher checks the full timeline, a surviving cut
      // or a pending append on Retry. Keep the failure available for
      // dismissal even when the original recording is incomplete.
      final video = draft.clips.firstOrNull?.video;
      if (!draft.postsAsSeries && !kIsWeb && video != null) {
        try {
          final videoPath = await video.safeFilePath();
          final videoFile = File(videoPath);
          if (!videoFile.existsSync()) {
            Log.warning(
              '⚠️ Pending publish draft ${draft.id} references missing video file: $videoPath',
              name: 'VideoPublishNotifier',
              category: LogCategory.video,
            );
            if (draft.sourceDraftId != null) {
              await _draftService.deleteDraft(draft.id);
              continue;
            }
          }
        } catch (e) {
          Log.warning(
            '⚠️ Could not verify video file for draft ${draft.id}: $e',
            name: 'VideoPublishNotifier',
            category: LogCategory.video,
          );
          if (draft.sourceDraftId != null) {
            await _draftService.deleteDraft(draft.id);
            continue;
          }
        }
      }

      Log.info(
        '📤 Surfacing interrupted draft: ${draft.id}',
        name: 'VideoPublishNotifier',
        category: LogCategory.video,
      );

      backgroundPublishBloc.add(
        BackgroundPublishFailed(
          draft: draft,
          error:
              PublishError.fromPersistedString(draft.publishError) ??
              const PublishError(PublishErrorKind.interrupted),
        ),
      );
    }
  }

  Future<void> _resumeCollabRoomNotifications() async {
    final storage = _draftService;
    try {
      final drafts = await storage.getDraftsByPublishStatuses({
        PublishStatus.published,
      });
      final roomDrafts = drafts.where((draft) => draft.collabRoomId != null);
      if (!ref.mounted || roomDrafts.isEmpty) return;
      final publishService = await _createPublishService(
        isCollabRoomPost: true,
        onProgressChanged: ({required draftId, required progress}) {},
      );
      for (final draft in roomDrafts) {
        // One unreadable row must not keep the others' rooms from hearing.
        try {
          if (!ref.mounted ||
              await storage.isDraftOwnedByAnotherAccount(draft.id)) {
            continue;
          }
          final result = await publishService.publishVideo(draft: draft);
          if (result is PublishSuccess &&
              !result.collabRoomNotificationPending) {
            await storage.deleteDraft(draft.id);
          }
        } on Exception catch (error, stackTrace) {
          Log.warning(
            'Could not recover a Together room notification',
            category: .video,
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Could not recover Together room notifications',
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Updates upload progress (0.0 to 1.0).
  ///
  /// The upload calls this from inside its own pipeline and can outlive the
  /// notifier (see [publishVideo]), so it never throws once the notifier is
  /// disposed: a throw here would fail an upload that is still running.
  void setUploadProgress({required String draftId, required double progress}) {
    if (ref.mounted) state = state.copyWith(uploadProgress: progress);

    if (progress == 0.0 || progress == 1.0 || (progress * 100) % 10 == 0) {
      Log.info(
        '📊 Upload progress: ${(progress * 100).toStringAsFixed(0)}%',
        name: 'VideoPublishNotifier',
        category: .video,
      );
    }
  }

  /// Sets error state with user message.
  ///
  /// Only logs once the notifier is disposed, which a publish can outlive
  /// (see [publishVideo]): nothing reads that state any more.
  void setError(String userMessage) {
    if (ref.mounted) {
      state = state.copyWith(publishState: .error, errorMessage: userMessage);
    }

    Log.error(
      '❌ Publish error: $userMessage',
      name: 'VideoPublishNotifier',
      category: .video,
    );
  }

  /// Clears any error state.
  void clearError() {
    state = state.copyWith(publishState: .idle, errorMessage: '');
  }

  @visibleForTesting
  String collaboratorInviteWarningMessage(
    AppLocalizations l10n,
    int failedCount,
  ) {
    return l10n.videoPublishCollaboratorInviteWarning(failedCount);
  }

  /// Picks the snackbar line for a finished collaborator-invite retry.
  ///
  /// Transient failures (still queued) take priority; a blocked invite (a
  /// confirmed #176 policy block, or one addressed to its own creator, #8363)
  /// is terminal and reported apart from "still needs to send"; otherwise
  /// every invite was delivered.
  @visibleForTesting
  String collaboratorInviteRetryResultMessage(
    AppLocalizations l10n,
    CollaboratorInviteRetrySummary summary,
  ) {
    if (summary.failureCount > 0) {
      return collaboratorInviteWarningMessage(l10n, summary.failureCount);
    }
    if (summary.blockedCount > 0) {
      return l10n.profileCollaboratorInviteBlockedResult(summary.blockedCount);
    }
    return l10n.profileCollaboratorInviteRetryResult(0);
  }

  /// Publishes the video with ProofMode attestation and navigates to
  /// profile on success.
  ///
  /// The publish can outlive this notifier. An account switch disposes the
  /// container it lives in while the upload is still running, and `ref`
  /// throws from then on. The upload carries on with the services it was
  /// handed, so neither the failure paths here nor the callbacks the upload
  /// reports through may need `ref`.
  Future<void> publishVideo(
    BuildContext context,
    DivineVideoDraft requestedDraft,
  ) async {
    var draft = requestedDraft;
    // A parked series is itself the source now, even when its original
    // session used the reusable autosave slot.
    final sourceDraftId = draft.postsAsSeries && draft.publishStatus == .draft
        ? draft.id
        : draft.sourceDraftId ?? draft.id;
    if (state.publishState == .preparing ||
        _inFlightSourceDraftIds.contains(sourceDraftId)) {
      Log.warning(
        '⚠️ Publish already in progress, ignoring duplicate request',
        name: 'VideoPublishNotifier',
        category: .video,
      );
      return;
    }

    // Read before the first await: the failure copy below is still needed
    // once an account switch has disposed this notifier.
    final sharedPreferences = ref.read(sharedPreferencesProvider);

    Iterable<String> canonicalHashtags;
    try {
      canonicalHashtags = draft.stickerCredits.hashtagsWith(draft.hashtags);
    } catch (_) {
      // Corrupt overlay history is handled by the overlay-restore gate below
      // and by VideoPublishService (_stickerCreditsOf -> overlaysUnavailable).
      canonicalHashtags = HashtagExtractor.normalizeVideoHashtags(
        draft.hashtags,
      );
    }
    if (exceedsDraftMetadataLimit(draft, canonicalHashtags)) {
      final l10n = currentAppL10n(sharedPreferences);
      final message = l10n.publishErrorMessage(
        PublishErrorKind.metadataLimitReached,
      );
      setError(message);
      _showPublishError(message);
      return;
    }

    _inFlightSourceDraftIds.add(sourceDraftId);
    state = state.copyWith(publishState: .preparing);
    final creationTracker = ref.read(creationAnalyticsTrackerProvider);
    final recorderMode =
        creationTracker.activeMode ?? VideoRecorderMode.capture;
    final isCollabRoomPost = draft.collabRoomId != null;

    CreationAnalyticsPublishAttempt? publishAttempt;
    try {
      publishAttempt = await creationTracker.publishStarted(recorderMode);
      Log.info(
        '📝 Starting video publish process',
        name: 'VideoPublishNotifier',
        category: .video,
      );

      final resumesParkedSeries =
          draft.postsAsSeries &&
          draft.publishStatus == PublishStatus.draft &&
          draft.id.startsWith('${VideoEditorConstants.publishPrefixId}_');
      // Library validation clears missing renders. A parked series may
      // still have a signed cut named after that render. Preserve the
      // original timeline and filename until the service checks the cut.
      final reconcileRender =
          resumesParkedSeries &&
          (draft.hasStaleFinalRender ||
              draft.finalRenderedClip?.hasResolvableVideoFile != true);
      if (reconcileRender) {
        final saved = await _draftService.getDraftById(draft.id);
        if (saved == null ||
            !saved.postsAsSeries ||
            saved.publishStatus != PublishStatus.draft) {
          throw StateError('Parked series is no longer available');
        }
        draft = saved;
      }

      if (!context.mounted) {
        await creationTracker.publishFailed(
          publishAttempt,
          reason: 'context_unmounted',
        );
        return;
      }

      // A render cached by an older renderer is rendered again, not published.
      DivineVideoClip? finalRenderedClip = draft.hasStaleFinalRender
          ? null
          : draft.finalRenderedClip;
      String? proofManifestJson = draft.proofManifestJson;

      // Stop-motion clips are stored as frames; render them to an mp4 (≥1s)
      // on demand here so every downstream consumer sees a normal video clip.
      // The failure copy is read up front (before any await, so no
      // BuildContext-across-async-gap) but only when a stop-motion render is
      // actually needed — a normal publish never depends on l10n being wired
      // up, and materialize is a no-op passthrough for a clip that already
      // has a video. A draft with no render of its own goes through
      // renderVideoToClip below, which materializes its own stop-motion clips
      // and reports an assembly failure the same way as any other render
      // failure — so that path needs the copy too.
      final needsStopMotionRender =
          (finalRenderedClip?.isStopMotion ?? false) ||
          (finalRenderedClip == null &&
              draft.clips.any((clip) => clip.isStopMotion));
      final stopMotionFailedMessage = needsStopMotionRender
          ? context.l10n.videoRecorderStopMotionAssembleFailed
          : null;

      final createSeries = ref.read(createSeriesForPublishProvider);

      // A 60s recording posts as a series of its parts: the one the creator
      // picked, or a new one named after its first part (#8105). While
      // series are off there is none to post its parts into. A reply belongs
      // to its thread and a challenge takes one video, so neither is a series.
      if (draft.postsAsSeries) {
        final refusal = draft.videoReplyContext != null
            ? 'series_reply'
            : draft.challengeContext != null
            ? 'series_challenge'
            : createSeries == null
            ? 'series_off'
            : null;
        if (refusal != null) {
          final message = currentAppL10n(
            sharedPreferences,
          ).videoSeriesNotCreated;
          setError(message);
          _showPublishError(message);
          await creationTracker.publishFailed(
            publishAttempt,
            reason: refusal,
          );
          return;
        }
        // Its episodes go out one after the other right away, so they cannot
        // wait for a post time. Refused here, before anything renders or the
        // screen moves on, so the creator sees why.
        if (draft.scheduledAt != null) {
          final message = currentAppL10n(
            sharedPreferences,
          ).videoSeriesScheduled;
          setError(message);
          _showPublishError(message);
          await creationTracker.publishFailed(
            publishAttempt,
            reason: 'series_scheduled',
          );
          return;
        }
        final source = draft.copyWith(clearFinalRenderedClip: true);
        final plan = finalRenderedClip == null
            ? source.remainingSeriesPlan
            : draft.remainingSeriesPlan;
        if (plan.hasSliver(source.remainingSeriesPlan)) {
          final message = currentAppL10n(sharedPreferences)
              .videoSeriesPartTooShort;
          setError(message);
          _showPublishError(message);
          await creationTracker.publishFailed(
            publishAttempt,
            reason: 'series_part_too_short',
          );
          return;
        }
        if (draft.seriesSelection == null) {
          draft = draft.copyWith(
            seriesSelection: NewVideoSeries.forRecording(
              draft.title,
              untitled: currentAppL10n(sharedPreferences).videoSeriesNewSeries,
            ),
            skipUpdateLastModified: true,
          );
        }
      }

      // A draft posted from the library can still ask for a new series. It
      // is created before anything renders, and the draft is saved pointing
      // at it, so a retry after it was created reuses it (#8105). While
      // series are off it is not created, and the video goes out in none.
      // A scheduled episode creates it now too: the video is signed now, and
      // joins the series when it goes live.
      if (draft.seriesSelection case final NewVideoSeries series
          when createSeries != null) {
        final pending = ref.read(pendingRecordingSeriesProvider);
        final storage = _draftService;
        final posted = draft;
        Future<ExistingVideoSeries?> create(NewVideoSeries request) =>
            createSeriesAtSavedAddress(
              request: request,
              previous: posted.pendingSeries,
              save: (attempt) async {
                if (!ref.mounted) return false;
                await storage.saveDraft(
                  posted.copyWith(
                    // An automatic name is not a choice to save.
                    seriesSelection: requestedDraft.seriesSelection,
                    pendingSeries: attempt,
                    skipUpdateLastModified: true,
                  ),
                );
                return ref.mounted;
              },
              createSeries: createSeries,
            );
        final created = draft.postsAsSeries
            ? await pending.create(
                owner: storage.ownerPubkey,
                draftId: draft.id,
                firstClipId: draft.clips.firstOrNull?.id,
                automatic: requestedDraft.seriesSelection == null,
                request: series,
                createSeries: create,
              )
            : await create(series);
        if (created == null) {
          final message = currentAppL10n(
            sharedPreferences,
          ).videoSeriesNotCreated;
          setError(message);
          _showPublishError(message);
          await creationTracker.publishFailed(
            publishAttempt,
            reason: 'series_not_created',
          );
          return;
        }
        draft = draft.copyWith(
          seriesSelection: created,
          pendingSeries: null,
          skipUpdateLastModified: true,
        );
        if (!ref.mounted) return;
        await storage.saveDraft(draft);
        if (draft.postsAsSeries) pending.saved(storage.ownerPubkey, draft.id);
      }

      if (finalRenderedClip != null && finalRenderedClip.isStopMotion) {
        DivineVideoClip? materialized;
        try {
          materialized = await StopMotionRenderService.materialize(
            finalRenderedClip,
          );
        } on RenderCanceledException {
          materialized = null;
        }
        if (materialized == null) {
          setError(stopMotionFailedMessage!);
          await creationTracker.publishFailed(
            publishAttempt,
            reason: 'stop_motion_render_failed',
          );
          return;
        }
        finalRenderedClip = materialized;
      }

      if (finalRenderedClip == null && !reconcileRender) {
        // Always render, never publish a source clip as-is. A draft persists
        // its editing parameters through `CompleteParameters.toMap`, which
        // drops the captured layers, timed filters, tune adjustments and audio
        // tracks — so the parameters restored from storage describe far less
        // than the user authored. `buildForDraft` rebuilds them (re-baking the
        // layers offscreen) before the render.
        //
        // The old shortcut of publishing a lone clip directly skipped the
        // render entirely and shipped the raw recording: no overlays, and no
        // trim, speed or volume either. That is what #5203 papered over by
        // hiding the Post action; rendering here is the actual fix.
        Log.info(
          '🎬 Rendering ${draft.clips.length} clip(s) for publish',
          name: 'VideoPublishNotifier',
          category: LogCategory.video,
        );

        final CompleteParameters? parameters;
        try {
          parameters = await DraftRenderParametersService(
            rasterizer: ref.read(layerRasterizerProvider),
          ).buildForDraft(draft);
        } on DraftOverlayRestoreException catch (error) {
          // The draft has overlays we cannot reproduce. Publishing anyway would
          // ship a video silently missing text/stickers the user can still see
          // in the draft — the #5203 failure — and a Nostr event cannot be
          // quietly corrected. Point them at the editor, which re-renders and
          // repopulates whatever went missing.
          Log.warning(
            '⚠️ Blocking publish: $error',
            name: 'VideoPublishNotifier',
            category: LogCategory.video,
          );
          final message = currentAppL10n(
            sharedPreferences,
          ).publishErrorOverlaysUnavailable;
          setError(message);
          _showPublishError(message);
          await creationTracker.publishFailed(
            publishAttempt,
            reason: 'overlays_unavailable',
          );
          return;
        }

        final (DivineVideoClip, String?) result;
        try {
          result = await _renderAskingAboutStickers(
            clips: await bakePendingCapturedChromaKeys(
              draft.clips,
              ref.read(clipManagerProvider.notifier).bakeCapturedChromaKey,
            ),
            parameters: parameters,
            editorStateHistory: draft.editorStateHistory,
            taskId: draft.id,
            maxOutputDuration:
                draft.maxOutputDuration ?? VideoEditorConstants.maxDuration,
          );
        } on VideoRenderFailedException catch (error) {
          // `setError` alone is invisible here: nothing on screen reads the
          // error state, so the `.preparing` scrim would just vanish (#6058).
          // A draft whose stop-motion assembly failed has its own copy, a
          // device out of storage gets the same message an upload would
          // (#7125), a sound that could not be fetched gets the
          // server-unreachable one, an animated sticker the user chose neither
          // to retry nor to keep still says it is missing, and more detached
          // clips than the device can decode send the user to the editor to put
          // some back: there is no timeline here (#10141).
          final l10n = currentAppL10n(sharedPreferences);
          final (message, analyticsReason) = switch (error.reason) {
            VideoRenderFailureReason.stopMotionAssembly => (
              stopMotionFailedMessage ??
                  l10n.publishErrorMessage(PublishErrorKind.generic),
              'stop_motion_render_failed',
            ),
            VideoRenderFailureReason.insufficientStorage => (
              l10n.publishErrorMessage(PublishErrorKind.lowStorage),
              'render_low_storage',
            ),
            VideoRenderFailureReason.audioUnavailable => (
              l10n.publishErrorMessage(PublishErrorKind.serverUnreachable),
              'render_audio_unavailable',
            ),
            VideoRenderFailureReason.stickerUnavailable => (
              l10n.videoMetadataAnimatedStickersMissingTitle,
              'render_sticker_unavailable',
            ),
            VideoRenderFailureReason.tooManyDetachedClips => (
              l10n.publishErrorDraftTooManyDetachedClips,
              'render_too_many_detached_clips',
            ),
            _ => (
              l10n.publishErrorMessage(PublishErrorKind.generic),
              'render_failed',
            ),
          };
          setError(message);
          _showPublishError(message);
          await creationTracker.publishFailed(
            publishAttempt,
            reason: analyticsReason,
          );
          return;
        }

        final (clip, proofJson) = result;
        finalRenderedClip = clip;
        proofManifestJson = proofJson;

        Log.info(
          '✅ Video rendered successfully for publish',
          name: 'VideoPublishNotifier',
          category: LogCategory.video,
        );
      }

      if (!reconcileRender &&
          finalRenderedClip != null &&
          shouldAttachCreatorIdentityProof(proofManifestJson)) {
        proofManifestJson = await _refreshProofWithCreatorIdentity(
          clip: finalRenderedClip,
          existingProofManifestJson: proofManifestJson,
        );
      }

      if (resumesParkedSeries &&
          context.mounted &&
          context.read<BackgroundPublishBloc>().isSeriesParked(draft.id)) {
        final message = currentAppL10n(
          sharedPreferences,
        ).publishErrorMessage(PublishErrorKind.interrupted);
        setError(message);
        _showPublishError(message);
        await creationTracker.publishFailed(
          publishAttempt,
          reason: 'series_publish_settling',
        );
        return;
      }
      final publishDraft = draft.copyWith(
        id: resumesParkedSeries
            ? draft.id
            : '${VideoEditorConstants.publishPrefixId}_'
                  '${DateTime.now().microsecondsSinceEpoch}',
        finalRenderedClip: finalRenderedClip,
        proofManifestJson: proofManifestJson,
        publishStatus: PublishStatus.publishing,
        clearPublishError: true,
        sourceDraftId: resumesParkedSeries
            ? draft.sourceDraftId
            : sourceDraftId,
        publishAttempts: draft.publishAttempts + 1,
      );

      Log.debug(
        '💾 Saving publish draft: ${publishDraft.id}',
        name: 'VideoPublishNotifier',
        category: .video,
      );
      final storage = _draftService;
      await storage.saveDraft(publishDraft);

      Log.info(
        '📤 Uploading video',
        name: 'VideoPublishNotifier',
        category: .video,
      );

      if (!context.mounted) {
        if (publishDraft.postsAsSeries) {
          // Nothing uploads this copy, which hides its original from the
          // Library, so list it as a draft in the original's place.
          await storage.updatePublishStatus(
            draftId: publishDraft.id,
            status: PublishStatus.draft,
          );
        }
        await creationTracker.publishFailed(
          publishAttempt,
          reason: 'context_unmounted',
        );
        return;
      }

      final backgroundPublishBloc = context.read<BackgroundPublishBloc>();
      final publishService = await _createPublishService(
        isCollabRoomPost: isCollabRoomPost,
        onProgressChanged: ({required draftId, required progress}) {
          // The bloc closes with the account that started the publish, while
          // the upload goes on reporting.
          backgroundPublishBloc.addIfOpen(
            BackgroundPublishProgressChanged(
              draftId: draftId,
              progress: progress,
            ),
          );
        },
      );

      final publishmentProcess = publishService.publishVideo(
        draft: publishDraft,
        seriesControl: backgroundPublishBloc,
      );
      final videoReplyContext = publishDraft.videoReplyContext;
      final isVideoReply = videoReplyContext != null;
      backgroundPublishBloc.add(
        BackgroundPublishRequested(
          draft: publishDraft,
          publishmentProcess: publishmentProcess,
        ),
      );
      var didNavigate = false;
      final postPublishExperiment = ref.read(postPublishExperimentProvider);

      if (context.mounted && _willBeScheduled(publishDraft)) {
        // The post is not live yet, so the profile has nothing to show; the
        // Scheduled section above the drafts is where it can be watched,
        // moved or withdrawn.
        context.go(RoutePaths.libraryDrafts);
        didNavigate = true;
      } else if (context.mounted && videoReplyContext != null) {
        final destination = videoReplyPublishDestinationFor(videoReplyContext);
        context.go(destination.path, extra: destination.extra);
        unawaited(
          postPublishExperiment.screenShown(
            publishId: publishDraft.id,
            destination: 'video_reply',
            variant: PostPublishVariant.control,
          ),
        );
        didNavigate = true;
      } else {
        // Navigate to current user's profile
        final authService = ref.read(authServiceProvider);
        final currentNpub = authService.currentNpub;
        if (currentNpub != null && context.mounted) {
          context.go(ProfileScreenRouter.pathForNpub(currentNpub));
          final variant = postPublishExperiment.variantForUser(
            authService.currentPublicKeyHex,
          );
          unawaited(
            postPublishExperiment.screenShown(
              publishId: publishDraft.id,
              destination: 'profile',
              variant: variant,
              isExperimentExposure: true,
            ),
          );
          didNavigate = true;
        }
      }

      if (isVideoReply) {
        ref.read(videoReplyContextProvider.notifier).clear();
      }

      if (didNavigate) {
        // Clear editor state after navigation animation completes (~350ms).
        // Draft is already saved for background upload.
        Future.delayed(
          const Duration(milliseconds: 600),
          // A series retires only its own autosave in the publish write.
          // By now the slot may already belong to a different recording.
          () => clearAll(
            keepAutosavedDraft: isCollabRoomPost || draft.postsAsSeries,
          ),
        );
      }

      final result = await publishmentProcess;

      // Handle result
      switch (result) {
        case PublishSuccess():
          await creationTracker.publishSucceeded(publishAttempt);
          Log.info(
            '🎉 Video published successfully',
            name: 'VideoPublishNotifier',
            category: .video,
          );
          if (result.hasInviteWarnings) {
            _showCollaboratorInviteWarning(warnings: result.inviteWarnings);
          }
          if (result.audioReuseDegraded) {
            _showAudioReuseDegradedWarning();
          }

        case PublishScheduled(
          :final eventId,
          :final publishAt,
          :final audioReuseDegraded,
        ):
          await creationTracker.publishSucceeded(publishAttempt);
          Log.info(
            '📅 Video scheduled: $eventId for ${publishAt.toIso8601String()}',
            name: 'VideoPublishNotifier',
            category: .video,
          );
          if (audioReuseDegraded) {
            _showAudioReuseDegradedWarning();
          }

        case PublishError(:final kind, :final serverName, :final rawFallback):
          // Of the series episodes that went out before the failed one.
          if (result.inviteWarnings.isNotEmpty) {
            _showCollaboratorInviteWarning(warnings: result.inviteWarnings);
          }
          if (result.audioReuseDegraded) _showAudioReuseDegradedWarning();
          final l10n = currentAppL10n(sharedPreferences);
          final message =
              rawFallback ??
              l10n.publishErrorMessage(kind, serverName: serverName);
          setError(message);
          await creationTracker.publishFailed(
            publishAttempt,
            reason: kind.name,
          );
          Log.error(
            '❌ Publish failed: $message',
            name: 'VideoPublishNotifier',
            category: .video,
          );
      }
    } catch (error, stackTrace) {
      Log.error(
        '❌ Failed to publish video: $error',
        name: 'VideoPublishNotifier',
        category: .video,
        error: error,
        stackTrace: stackTrace,
      );
      // Clear the `.preparing` guard so the re-entry guard doesn't reject every
      // retry, and surface the failure with a snackbar. This catch fires on a
      // pre-handoff throw — before the background publish bloc receives the
      // process — so nothing else would tell the user it failed (#6058).
      final l10n = currentAppL10n(sharedPreferences);
      final message = l10n.publishErrorMessage(PublishErrorKind.generic);
      setError(message);
      _showPublishError(message);
      if (publishAttempt != null) {
        await creationTracker.publishFailed(
          publishAttempt,
          reason: 'unexpected_error',
        );
      }
    } finally {
      _inFlightSourceDraftIds.remove(sourceDraftId);
      Log.info(
        '🏁 Publish process completed',
        name: 'VideoPublishNotifier',
        category: .video,
      );
    }
  }

  /// Renders the draft, asking what to do each time animated stickers did not
  /// download: try again, or go on with their still version.
  ///
  /// Throws as [VideoEditorRenderService.renderVideoToClip] does. The
  /// [StickersUnavailableException] only gets through once the user dismissed
  /// the question, or where there is no screen to ask on.
  Future<(DivineVideoClip, String?)> _renderAskingAboutStickers({
    required List<DivineVideoClip> clips,
    required Map<String, dynamic> editorStateHistory,
    required CompleteParameters? parameters,
    required String taskId,
    required Duration maxOutputDuration,
  }) => renderWithStickerFallback(
    parameters: parameters,
    render: (parameters) => VideoEditorRenderService.renderVideoToClip(
      clips: clips,
      parameters: parameters,
      editorStateHistory: editorStateHistory,
      taskId: taskId,
      maxOutputDuration: maxOutputDuration,
    ),
    choose: (missing) async {
      final context = NavigatorKeys.root.currentContext;
      if (context == null || !context.mounted) return null;
      return showAnimatedStickersMissingSheet(context, missing);
    },
  );

  /// Surfaces a publish failure the user would otherwise not see — the catch
  /// path clears the `.preparing` overlay but has no on-screen consumer of the
  /// error state, so without this the spinner just vanishes silently (#6058).
  void _showPublishError(String message) {
    final targetContext = NavigatorKeys.root.currentContext;
    if (targetContext == null || !targetContext.mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(targetContext);
    if (messenger == null) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
      ),
    );
  }

  /// The publish succeeded but the reusable sound the creator opted into did
  /// not. Saying so beats a plain success snackbar that hides a dropped
  /// sharing choice — the sound can still be attached by editing the video.
  void _showAudioReuseDegradedWarning() {
    final targetContext = NavigatorKeys.root.currentContext;
    if (targetContext == null || !targetContext.mounted) return;

    final messenger = ScaffoldMessenger.maybeOf(targetContext);
    if (messenger == null) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(targetContext.l10n.publishAudioReuseDegradedWarning),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 8),
      ),
    );
  }

  /// Warns that some collaborator invites did not go out, offering a retry.
  ///
  /// Resolves l10n nullably for the same reason as the publish-success
  /// snackbar in `main.dart`: a deactivated root element still reports
  /// `mounted` while every ancestor lookup returns null (#7289).
  void _showCollaboratorInviteWarning({
    required List<CollaboratorInviteWarning> warnings,
  }) {
    final targetContext = NavigatorKeys.root.currentContext;
    if (targetContext == null || !targetContext.mounted) return;

    final l10n = Localizations.of<AppLocalizations>(
      targetContext,
      AppLocalizations,
    );
    final messenger = ScaffoldMessenger.maybeOf(targetContext);
    if (l10n == null || messenger == null) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(collaboratorInviteWarningMessage(l10n, warnings.length)),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 8),
        action: SnackBarAction(
          label: l10n.profileCollaboratorInviteRetryAction,
          onPressed: () {
            unawaited(
              _retryCollaboratorInvites(
                messenger: messenger,
                warnings: warnings,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _retryCollaboratorInvites({
    required ScaffoldMessengerState messenger,
    required List<CollaboratorInviteWarning> warnings,
  }) async {
    final targetContext = NavigatorKeys.root.currentContext;
    if (targetContext == null || !targetContext.mounted) return;
    final l10n = Localizations.of<AppLocalizations>(
      targetContext,
      AppLocalizations,
    );
    if (l10n == null) return;
    // A publish that finished after an account switch shows its warning with
    // this notifier already disposed, and the repository holding its invites
    // went with it.
    final repository = ref.mounted
        ? ref.read(collaboratorInviteRecoveryRepositoryProvider)
        : null;
    if (repository == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.profileCollaboratorInviteRetryUnavailable),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final summary = await repository.retryPendingCollaboratorInvitesForVideo(
      videoAddress: warnings.first.videoAddress,
      collaboratorPubkeys: warnings.map(
        (warning) => warning.collaboratorPubkey,
      ),
    );
    final message = collaboratorInviteRetryResultMessage(l10n, summary);
    messenger.showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<String?> _refreshProofWithCreatorIdentity({
    required DivineVideoClip clip,
    String? existingProofManifestJson,
  }) async {
    final filePath = await clip.requireVideo.safeFilePath();

    Log.info(
      '🔐 Generating proof manifest for video',
      name: 'VideoPublishNotifier',
      category: LogCategory.video,
    );

    try {
      final creatorBindingAssertion = await ref
          .read(c2paCreatorBindingFactoryProvider)
          .create(filePath);
      if (creatorBindingAssertion == null) {
        return existingProofManifestJson;
      }

      final profile = ref.read(authServiceProvider).currentProfile;
      final claimedNip05 = profile?.nip05;
      VerifierClaimBundle? verifierBundle;
      final verifierRequest = _buildVerifierClaimRequest(
        creatorBindingAssertion: creatorBindingAssertion,
        nip05: claimedNip05,
      );
      if (_hasOptionalVerifierClaims(verifierRequest)) {
        verifierBundle = await fetchOptionalVerifiedIdentity(verifierRequest);
      }

      final proofData = await NativeProofModeService.proofFile(
        File(filePath),
        creatorBindingAssertion: creatorBindingAssertion,
        cawgIdentityAssertion: verifierBundle?.identityAssertionPayload,
        verifiedIdentityBundle: verifierBundle?.toJson(),
        // A rendered video is an edit. The render signed it against its
        // clips; when that did not happen, signing it here as a fresh capture
        // would vouch for footage nobody recorded (#9893), so it stays
        // unsigned and only gains the identity metadata.
        derivedFrom: const [],
      );

      final proofManifestJson = proofData != null
          ? jsonEncode(
              _withRenderedC2paOutcome(proofData, existingProofManifestJson),
            )
          : null;
      if (proofManifestJson != null) {
        Log.info(
          '✅ Proof manifest generated successfully',
          name: 'VideoPublishNotifier',
          category: LogCategory.video,
        );
        return proofManifestJson;
      }

      Log.warning(
        '⚠️ Proof manifest generation returned null',
        name: 'VideoPublishNotifier',
        category: LogCategory.video,
      );
      return existingProofManifestJson;
    } catch (error, stackTrace) {
      Log.warning(
        'Failed to attach creator identity proof metadata: '
        '$error\n$stackTrace',
        name: 'VideoPublishNotifier',
        category: LogCategory.video,
      );
      return existingProofManifestJson;
    }
  }

  VerifierClaimRequest _buildVerifierClaimRequest({
    required NostrCreatorBindingAssertion creatorBindingAssertion,
    String? nip05,
    String? website,
  }) {
    return VerifierClaimRequest(
      pubkey: creatorBindingAssertion.pubkey,
      nip05: nip05,
      website: website,
      creatorBindingAssertionLabel: creatorBindingAssertion.assertionLabel,
      creatorBindingPayloadJson: creatorBindingAssertion.payloadJson,
    );
  }

  bool _hasOptionalVerifierClaims(VerifierClaimRequest request) {
    return request.nip05 != null ||
        request.website != null ||
        request.socialHandles.isNotEmpty;
  }

  /// Resets state to initial values.
  void reset() {
    state = const VideoPublishProviderState();

    Log.info(
      '🔄 Video publish state reset',
      name: 'VideoPublishNotifier',
      category: .video,
    );
  }
}
