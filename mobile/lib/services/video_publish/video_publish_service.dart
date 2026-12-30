// ABOUTME: Service for publishing videos to Nostr with upload management
// ABOUTME: Handles video upload to Blossom servers, retry logic, and Nostr event creation

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/extensions/draft_audio_tracks_extensions.dart';
import 'package:openvine/extensions/draft_content_warning_extensions.dart';
import 'package:openvine/extensions/edited_audio_tracks.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/held_post_event.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/models/video_publish/video_publish_state.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/repositories/scheduled_posts_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/language_preference_service.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_publish/draft_caption_track.dart';
import 'package:openvine/services/video_publish/draft_mention_resolution_text.dart';
import 'package:openvine/services/video_publish/draft_publish_metadata_guard.dart';
import 'package:openvine/services/video_publish/draft_sticker_regions.dart';
import 'package:openvine/services/video_publish/draft_upload_materializer.dart';
import 'package:openvine/services/video_publish/legacy_draft_render_recovery.dart';
import 'package:openvine/services/video_publish/publish_error_classification.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/publish_timeline.dart';
import 'package:openvine/services/video_publish/published_room_notification.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';
import 'package:openvine/services/video_publish/series_parts_publish.dart';
import 'package:openvine/utils/collaborator_tags.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:unified_logger/unified_logger.dart';

export 'package:openvine/models/video_publish/publish_result.dart';

/// Callbacks for VideoPublishService to communicate state changes.
/// This abstraction makes the service testable without Riverpod dependencies.
typedef OnStateChanged = void Function(VideoPublishState state);
typedef OnProgressChanged = void Function({
  required String draftId,
  required double progress,
});

class VideoPublishService {
  VideoPublishService({
    required this.uploadManager,
    required this.authService,
    required this.videoEventPublisher,
    required this.blossomService,
    required this.draftService,
    required this.onProgressChanged,
    required this.isDmRestricted,
    this.collaboratorInviteService,
    this.languagePreferenceService,
    this.mentionResolutionService,
    this.rerenderDraft,
    this.checkFlashes,
    this.scheduledPostsRepository,
    this.privateVideosRepository,
    Future<void> Function(String roomId, String videoAddress)?
    onCollabVideoPublished,
    AppendSeriesEpisode? appendToSeries,
    CutSeriesPart? cutSeriesPart,
    PerformanceTraceMonitor? performanceMonitor,
    DraftUploadMaterializer draftMaterializer = const DraftUploadMaterializer(),
    Duration subtitlePublishTimeout = _defaultSubtitlePublishTimeout,
  }) : _roomNotification = PublishedRoomNotification(
         storage: draftService,
         currentPubkey: () => authService.currentPublicKeyHex,
         send: onCollabVideoPublished,
       ),
       _seriesEpisode = PublishedSeriesEpisode(
         append: appendToSeries,
         currentPubkey: () => authService.currentPublicKeyHex,
       ),
       _seriesParts = SeriesPartsPublish(
         drafts: draftService,
         onProgress: onProgressChanged,
         cut: cutSeriesPart,
         addEpisode: PublishedSeriesEpisode(
           append: appendToSeries,
           currentPubkey: () => authService.currentPublicKeyHex,
         ).addAgain,
       ),
       _draftMaterializer = draftMaterializer,
       _performanceMonitor =
           performanceMonitor ?? const NoOpPerformanceTraceMonitor(),
       _subtitlePublishTimeout = subtitlePublishTimeout;

  /// Manages background video uploads.
  final UploadManager uploadManager;

  /// Handles user authentication.
  final AuthService authService;

  /// Publishes video events to Nostr.
  final VideoEventPublisher videoEventPublisher;

  /// Handles Blossom server interactions.
  final BlossomUploadService blossomService;

  /// Manages video draft storage.
  final DraftStorageService draftService;

  /// Sends encrypted collaborator invites after a video publish succeeds.
  final CollaboratorInviteService? collaboratorInviteService;

  /// Holds pre-signed events for a later publish time (#3538). Without it a
  /// draft with a `scheduledAt` fails as [PublishErrorKind.scheduleRejected]
  /// rather than posting now.
  final ScheduledPostsRepository? scheduledPostsRepository;

  /// Keeps videos that are uploaded for their creator alone. Without it a
  /// draft that [DivineVideoDraft.postsPrivately] is refused, never posted.
  final PrivateVideosRepository? privateVideosRepository;

  final PublishedRoomNotification _roomNotification;
  final PublishedSeriesEpisode _seriesEpisode;

  /// Publishes a 60s draft as its series, one part after the other.
  final SeriesPartsPublish _seriesParts;

  /// Callback when upload progress changes.
  final OnProgressChanged onProgressChanged;

  /// Whether the signed-in account may message only Divine's own accounts, a
  /// protected minor; see [protectedAccountStickerError].
  final bool Function() isDmRestricted;

  /// Language preference for NIP-32 tagging.
  final LanguagePreferenceService? languagePreferenceService;

  /// Resolves typed mentions before publishing Nostr video events.
  final MentionResolutionService? mentionResolutionService;

  /// Rebuilds an invalidated draft from its saved editor state before retrying.
  ///
  /// The app injects its layer rasterizer through this boundary. Without a
  /// renderer, legacy drafts fail closed rather than uploading source clips.
  final Future<DivineVideoDraft> Function(DivineVideoDraft draft)?
  rerenderDraft;

  /// Measures whether the final render flashes beyond WCAG 2.3.1 when the
  /// editor has not, so a flashing video gets its warning; see
  /// `FlashCheckService.measureDraft`. Must not throw.
  final Future<DivineVideoDraft> Function(DivineVideoDraft draft)? checkFlashes;

  /// Reports the publish phase breakdown to Firebase Performance. Optional so
  /// unit tests get the no-op monitor and never reach Firebase.
  final PerformanceTraceMonitor _performanceMonitor;
  final DraftUploadMaterializer _draftMaterializer;

  /// Deadline for each optional caption-asset network step. Captions are
  /// best-effort, so a stalled upload / relay publish must never hold up the
  /// primary video event. An upload timeout yields no refs; a later relay
  /// timeout preserves the direct VTT URL.
  final Duration _subtitlePublishTimeout;

  static const Duration _defaultSubtitlePublishTimeout = Duration(seconds: 30);

  /// Share of the publish bar owned by the upload.
  ///
  /// Everything after it — resolving mentions, signing and broadcasting the
  /// Nostr event, sending collaborator invites — measured ~2s on device back
  /// when draft reclamation was still part of that tail (#6548 moved it to
  /// the bloc), and the bar used to reach 100% before any of it ran. The
  /// remainder is handed out at the boundaries below so the bar never claims
  /// to be done while it isn't.
  static const double _uploadProgressShare = 0.85;

  /// Reached once mentions and subtitle assets are resolved.
  static const double _progressAfterMetadata = 0.88;

  /// Reached once the Nostr event is signed. Signing is a remote Keycast
  /// round-trip, so it is worth its own step inside the publish phase.
  static const double _progressAfterSigning = 0.92;

  /// Reached once the Nostr event is accepted.
  static const double _progressAfterNostr = 0.97;

  /// Maps an upload's own 0..1 progress onto the share of the bar it owns.
  void _reportUploadProgress(String draftId, double uploadProgress) {
    _seriesParts.report(
      draftId: draftId,
      progress: uploadProgress.clamp(0.0, 1.0) * _uploadProgressShare,
    );
  }

  /// Tracks the current background upload ID.
  String? _backgroundUploadId;

  /// Publishes a video draft.
  /// Returns [PublishSuccess] on success, [PublishError] on failure.
  ///
  /// Wraps the publish in a [PublishTimeline] so every run emits per-phase
  /// timing plus a summary line and a `video_publish` performance trace,
  /// whichever way it ends. A series has no timeline of its own, only one for
  /// each part it publishes.
  ///
  /// A successful publish does *not* delete the draft. Reclaiming the draft
  /// row and its unreferenced media is `BackgroundPublishBloc`'s job
  /// (`_deletePublishedDrafts`), which runs after the success state is emitted
  /// — the video is already live at that point, so making the caller wait on
  /// garbage collection only delays the UI (#6548). The bloc also deletes the
  /// source draft this publish copy came from, which this service never saw.
  Future<PublishResult> publishVideo({
    required DivineVideoDraft draft,
    SeriesPublishControl? seriesControl,
  }) async {
    if (draft.isLocalOnly ||
        (draft.postsPrivately &&
            (privateVideosRepository == null || !draft.canPostPrivately))) {
      return const PublishError(PublishErrorKind.localOnly);
    }
    if (draft.publishStatus == PublishStatus.published) {
      return _roomNotification.recover(draft);
    }
    if (draft.postsAsSeries) {
      final rejection = SeriesPartsPublish.validateTarget(
        draft,
        isEpisode: _seriesEpisode.includes(draft),
      );
      if (rejection != null) return rejection;
      final owner = authService.currentPublicKeyHex;
      if (await draftService.isDraftOwnedByAnotherAccount(draft.id) ||
          _publishOwnerChanged(owner)) {
        return const PublishError(PublishErrorKind.accountChanged);
      }
      // Out before the rest had a render, so every later result adds it.
      PublishSuccess? resumedEpisode;
      try {
        _backgroundUploadId = null;
        Future<PublishResult> publishPart(DivineVideoDraft part) async {
          _backgroundUploadId = null; // Each part uploads a file of its own.
          // A cut can outlive the account that started it.
          if (authService.currentPublicKeyHex != owner) {
            return const PublishError(PublishErrorKind.accountChanged);
          }
          return publishVideo(draft: part);
        }

        var toRender = draft;
        if (draft.finalRenderedClip?.hasResolvableVideoFile != true ||
            draft.hasStaleFinalRender) {
          final saved = await draftService.getDraftById(draft.id);
          if (saved != null && saved.postsAsSeries) {
            final savedRejection = SeriesPartsPublish.validateTarget(
              saved,
              isEpisode: _seriesEpisode.includes(saved),
            );
            if (savedRejection != null) return savedRejection;
            final hasRender =
                saved.finalRenderedClip?.hasResolvableVideoFile ?? false;
            toRender = hasRender
                ? saved
                : saved.copyWith(clearFinalRenderedClip: true);
            if (!hasRender || saved.hasStaleFinalRender) {
              final resumed = await _seriesParts.resumeBeforeRender(
                saved,
                publishPart,
                sameOwner: () => authService.currentPublicKeyHex == owner,
                control: seriesControl,
              );
              if (resumed.result != null) return resumed.result!;
              if (resumed.advanced != null) {
                resumedEpisode = resumed.episode;
                toRender = resumed.advanced!.copyWith(
                  clearFinalRenderedClip: true,
                );
              }
            }
          }
        }
        if (authService.currentPublicKeyHex != owner ||
            (seriesControl?.isSeriesParked(draft.id) ?? false)) {
          return const PublishError(
            .accountChanged,
          ).afterEpisodes(resumedEpisode);
        }
        // A surviving cut or final append can complete without sources.
        // Only an explicit edit may shorten a timeline before rendering.
        if ((toRender.finalRenderedClip == null ||
                toRender.hasStaleFinalRender) &&
            toRender.clips.any((clip) => !clip.hasResolvableVideoFile)) {
          return const PublishError(.interrupted).afterEpisodes(resumedEpisode);
        }
        final rendered = await recoverLegacyDraftRender(
          toRender,
          currentPubkey: () => authService.currentPublicKeyHex,
          render: rerenderDraft,
        );
        if (rendered == null ||
            (seriesControl?.isSeriesParked(draft.id) ?? false)) {
          return const PublishError(
            .accountChanged,
          ).afterEpisodes(resumedEpisode);
        }
        if (!identical(rendered, toRender)) {
          // A retry must use the same render as an episode whose reply was lost.
          await (seriesControl?.saveSeriesProgress(rendered) ??
              draftService.saveDraft(rendered));
        }
        final result = await _seriesParts.publish(
          rendered,
          publishPart,
          control: seriesControl,
        );
        return result.afterEpisodes(resumedEpisode);
      } catch (error, stackTrace) {
        Log.error(
          'Publishing series draft ${draft.id} failed',
          category: .video,
          error: error,
          stackTrace: stackTrace,
        );
        // Keep the durable part/membership checkpoint intact on render failure.
        final failure = await _publishErrorFor(error);
        return failure.afterEpisodes(resumedEpisode);
      }
    }
    final timeline = PublishTimeline(
      draft.id,
      performanceMonitor: _performanceMonitor,
    );
    PublishResult? result;
    try {
      // Inside `run` so the phases the upload and Nostr legs time for
      // themselves are attributed to this publish's trace.
      return result = await timeline.run<PublishResult>(
        () => _publishVideo(originalDraft: draft, timeline: timeline),
      );
    } finally {
      timeline.finish(
        outcome: switch (result) {
          PublishSuccess() => 'success',
          PublishedPrivately() => 'private',
          PublishScheduled() => 'scheduled',
          PublishError(:final kind) => 'error:${kind.name}',
          null => 'threw',
        },
      );
    }
  }

  // The storage service keeps the account it was created for. Its ownership
  // query can still succeed after the active account has changed.
  bool _publishOwnerChanged(String? owner) {
    final storageOwner = draftService.ownerPubkey;
    return authService.currentPublicKeyHex != owner ||
        (owner != null && storageOwner != null && storageOwner != owner);
  }

  Future<PublishResult> _publishVideo({
    required DivineVideoDraft originalDraft,
    required PublishTimeline timeline,
  }) async {
    var draft = originalDraft;
    // A Together post cannot wait: its room is told when the video goes out.
    // A series episode can: the scheduled-post outbox adds it to its series
    // once it goes live.
    if (draft.scheduledAt != null && draft.collabRoomId != null) {
      return const PublishError(PublishErrorKind.scheduleRejected);
    }
    // An account switch while the upload was in flight leaves the previous
    // account's draft reachable from this session. Publishing it would sign the
    // video with the wrong identity, and the `publishing` save below would
    // reassign the draft's owner on the way — so bail out before either.
    final pubkey = authService.currentPublicKeyHex;
    if (await draftService.isDraftOwnedByAnotherAccount(draft.id) ||
        _publishOwnerChanged(pubkey)) {
      Log.warning(
        '🚫 Refusing to publish draft ${draft.id}: it belongs to another '
        'account',
        category: .video,
      );
      _backgroundUploadId = null;
      return const PublishError(PublishErrorKind.accountChanged);
    }

    try {
      // Enforce the 64 KiB budget against the canonical outbound hashtag set
      // (including Hashtag and Add Yours stickers) before render/upload/sign.
      final (:stickerCredits, :hashtags, :exceedsLimit) =
          resolveDraftPublishMetadata(draft);
      if (exceedsLimit) {
        _backgroundUploadId = null;
        return const PublishError(PublishErrorKind.metadataLimitReached);
      }
      // Both would be posted for everyone ahead of the video.
      if (draft.postsPrivately &&
          (stickerCredits.poll != null ||
              stickerCredits.calendarEvent != null)) {
        _backgroundUploadId = null;
        return const PublishError(PublishErrorKind.localOnly);
      }
      // Validated storage loads clear old renders but retain their version.
      // Startup retries enter here directly, bypassing the editor/provider's
      // render step. Rebuild before looking up an upload by its old file path.
      if (draft.finalRenderVersion !=
          DivineVideoDraft.currentFinalRenderVersion) {
        _backgroundUploadId = null;
        final rendered = await recoverLegacyDraftRender(
          draft,
          currentPubkey: () => authService.currentPublicKeyHex,
          render: rerenderDraft,
        );
        if (rendered == null) {
          return const PublishError(.accountChanged);
        }
        draft = rendered;
      }

      // The editor offers a protected minor neither a question nor an RSVP
      // sticker; a draft placed before the restriction is refused here.
      final refused = isDmRestricted()
          ? protectedAccountStickerError(
              draft.finalRenderedClip?.stickerRegions ?? const [],
            )
          : null;
      if (refused != null) {
        Log.warning(
          '🚫 Refusing to publish draft ${draft.id}: ${refused.name}',
          category: .video,
        );
        return PublishError(refused);
      }

      if (checkFlashes case final check?) {
        // Like a render, it can outlive an account switch.
        final checkPubkey = authService.currentPublicKeyHex;
        draft = await check(draft);
        if (authService.currentPublicKeyHex != checkPubkey) {
          _backgroundUploadId = null;
          return const PublishError(PublishErrorKind.accountChanged);
        }
      }

      // Check if we have a background upload ID and its status.
      if (_backgroundUploadId case final uploadId?) {
        final owner = authService.currentPublicKeyHex;
        final error = await _handleActiveUpload(draft, uploadId);
        // Resolving the output file or waiting for an active transfer can
        // outlive the session that owns the draft.
        if (authService.currentPublicKeyHex != owner) {
          _backgroundUploadId = null;
          return const PublishError(.accountChanged);
        }
        if (error != null) return error;
      }

      final publishing = draft.copyWith(publishStatus: .publishing);
      await draftService.saveDraft(publishing);

      // Verify user is fully authenticated
      if (!authService.isAuthenticated) {
        Log.warning(
          '⚠️ User not authenticated, cannot publish',
          category: .video,
        );
        _backgroundUploadId = null;
        return const PublishError(PublishErrorKind.notSignedIn);
      }
      // Saving the publishing draft can outlive the session that started it.
      if (pubkey == null || authService.currentPublicKeyHex != pubkey) {
        _backgroundUploadId = null;
        return const PublishError(.accountChanged);
      }
      final seriesCoordinate = _seriesEpisode.coordinateFor(draft, pubkey);
      final collaboratorPubkeys = canonicalCollaboratorPubkeys(
        identifiers: draft.collaboratorPubkeys,
        creatorIdentifier: pubkey,
      );

      // Use existing upload if available, otherwise start new upload
      final pendingUpload = await timeline.measure(
        PublishPhases.upload,
        () => _getOrCreateUpload(pubkey, draft, hashtags: hashtags),
      );
      if (pendingUpload == null) {
        Log.error('❌ Upload creation failed', category: .video);
        final failedUpload = _backgroundUploadId != null
            ? uploadManager.getUpload(_backgroundUploadId!)
            : null;
        return await _handleUploadError(
          failedUpload?.errorMessage ?? 'Upload failed',
          StackTrace.current,
          draft,
        );
      }

      // Check if upload failed
      if (pendingUpload.status == .failed) {
        Log.error(
          '❌ Upload status is failed: ${pendingUpload.errorMessage}',
          category: .video,
        );
        return await _handleUploadError(
          pendingUpload.errorMessage ?? 'Upload failed',
          StackTrace.current,
          draft,
        );
      }

      if (_uploadedThumbnailUrl(pendingUpload) == null) {
        Log.error(
          '❌ Upload is missing required CDN thumbnail URL',
          category: .video,
        );
        return await _handleUploadError(
          Exception('Thumbnail upload failed'),
          StackTrace.current,
          draft,
        );
      }

      // Publish Nostr event
      Log.info('📝 Publishing Nostr event...', category: .video);

      final mentionedPubkeys = await timeline.measure(
        PublishPhases.mentions,
        () async => [
          ...await _resolveMentionedPubkeys(
            draft,
            currentUserPubkey: pubkey,
            collaboratorPubkeys: collaboratorPubkeys,
          ),
          ..._stickerMentionedPubkeys(
            stickerCredits,
            currentUserPubkey: pubkey,
            collaboratorPubkeys: collaboratorPubkeys,
          ),
        ],
      );

      if (draft.scheduledAt != null && scheduledPostsRepository == null) {
        // No outbox to hold the signed event: the session cannot schedule
        // yet. Posting now would publish something the creator timed for
        // later, so refuse and leave the choice to them.
        Log.warning(
          'Draft ${draft.id} has a publish time but no scheduled-post outbox; '
          'refusing to post it now',
          category: .video,
        );
        return const PublishError(PublishErrorKind.scheduleRejected);
      }

      // Decided once: the captions, the sound and the video must agree on when
      // they become public.
      final scheduledAt = _effectiveScheduledAt(draft);
      Event? heldCaptions;
      final captionTrack = draftCaptionTrack(draft);
      final textTrackRefs = captionTrack != null
          ? await timeline.measure(
              PublishPhases.subtitles,
              () => _publishSubtitleAssets(
                captionTrack,
                pendingUpload,
                isPrivate: draft.postsPrivately,
                scheduledAt: scheduledAt,
                onHeld: (event) => heldCaptions = event,
              ),
            )
          : const <String>[];

      // A failed "Only me" upload leaves files closed that this post reuses.
      if (!draft.postsPrivately) {
        await privateVideosRepository?.openFiles([
          pendingUpload.cdnUrl,
          pendingUpload.thumbnailPath,
          ...textTrackRefs,
        ]);
      }

      _seriesParts.report(draftId: draft.id, progress: _progressAfterMetadata);

      var audioReuseDegraded = false;
      final expireTime = draft.expireTime;
      Event? scheduledEvent;
      HeldPostEvent? heldSound;
      Event? publishedEvent;
      Event? privateEvent;
      final playedSound = draft.playedSelectedSound;
      final published = await timeline.measure(
        PublishPhases.nostr,
        () => videoEventPublisher.publishVideoEvent(
          upload: pendingUpload,
          title: draft.title,
          description: draft.description,
          hashtags: hashtags,
          // Relative to the moment the post goes live, which for a scheduled
          // post is its publish time rather than now.
          expirationTimestamp: expireTime != null
              ? (scheduledAt ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000 +
                    expireTime.inSeconds
              : null,
          allowAudioReuse: draft.allowAudioReuse,
          allowVideoReuse: draft.allowVideoReuse,
          collaboratorPubkeys: collaboratorPubkeys.toList(),
          mentionedPubkeys: mentionedPubkeys,
          linkUrls: stickerCredits.links.toList(),
          stickerRegions: publishedDraftStickerRegions(draft),
          // Published ahead of the video, whose poll sticker then points to it.
          poll: stickerCredits.poll,
          // Likewise for the calendar event an RSVP sticker points to.
          calendarEvent: stickerCredits.calendarEvent,
          inspiredByAddressableId: draft.inspiredByVideo?.addressableId,
          inspiredByRelayUrl: draft.inspiredByVideo?.relayUrl,
          inspiredByNpubs: draft.inspiredByNpubs,
          clipSourceCredits: draft.clipSourceCredits,
          seriesCoordinate: seriesCoordinate,
          selectedAudio: playedSound,
          creditedSounds: draft.editorAudioTracks,
          audioShareAttribution: draft.audioShareAttribution,
          selectedAudioEventId: playedSound?.id,
          selectedAudioRelay: playedSound?.sourceVideoRelay,
          language: languagePreferenceService?.declaredContentLanguage,
          // The creator's picks plus the warnings the edit makes mandatory,
          // so a draft posted straight from the library carries them too.
          contentWarning: ContentLabel.toCsv(draft.effectiveContentWarnings),
          thumbnailTimestamp: draft.thumbnailTimestamp,
          replyContext: draft.videoReplyContext,
          addReplyToFeed: draft.shareReplyToFeed,
          textTrackRefs: textTrackRefs,
          textTrackLang: captionTrack != null
              ? _languageCode(captionTrack.languageTag)
              : 'en',
          onEventSigned: () => _seriesParts.report(
            draftId: draft.id,
            progress: _progressAfterSigning,
          ),
          onAudioReuseDegraded: () => audioReuseDegraded = true,
          onPublishedEvent: (event) => publishedEvent = event,
          scheduledAt: scheduledAt,
          onScheduledEventSigned: scheduledAt == null
              ? null
              : (event, sound) {
                  scheduledEvent = event;
                  heldSound = sound;
                },
          onPrivateEventSigned: draft.postsPrivately
              ? (event) => privateEvent = event
              : null,
        ),
      );

      if (!published) {
        Log.error('❌ Failed to publish Nostr event', category: .video);
        return await _handleUploadError(
          Exception('Failed to publish Nostr event'),
          StackTrace.current,
          draft,
        );
      }

      _seriesParts.report(draftId: draft.id, progress: _progressAfterNostr);

      if (draft.postsPrivately) {
        final result = await timeline.measure(
          PublishPhases.private,
          () => _keepPrivate(pendingUpload, privateEvent!),
        );
        _seriesParts.report(draftId: draft.id, progress: 1);
        return result;
      }

      if (scheduledAt != null) {
        // The publisher hands a scheduled event over before it returns true.
        // Without it nothing was broadcast or queued, and carrying on would
        // report the post live and let the caller delete its draft; failing
        // keeps the draft for a retry.
        final signedForLater = scheduledEvent!;
        // Collaborator invites link to the live video, and a series must not
        // list an episode no one can watch yet, so both wait for the post to
        // go live: the scheduled-post coordinator runs them then.
        final result = await timeline.measure(
          PublishPhases.schedule,
          () => _scheduleSignedEvent(
            draft: draft,
            upload: pendingUpload,
            event: signedForLater,
            heldEvents: [
              ?heldSound,
              if (heldCaptions case final captions?) HeldPostEvent(captions),
            ],
            publishAt: scheduledAt,
            audioReuseDegraded: audioReuseDegraded,
          ),
        );
        _seriesParts.report(draftId: draft.id, progress: 1);
        return result;
      }

      final signedBody = publishedEvent == null
          ? null
          : jsonEncode(publishedEvent!.toJson());
      final recorded = await _roomNotification.record(
        draft,
        signedBody,
        pubkey,
      );
      final inviteWarnings = await timeline.measure(
        PublishPhases.invites,
        () => _sendCollaboratorInvites(
          draft: draft,
          upload: pendingUpload,
          creatorPubkey: pubkey,
          collaboratorPubkeys: collaboratorPubkeys,
        ),
      );

      _seriesParts.report(draftId: draft.id, progress: 1);

      Log.info('📝 Published successfully', category: .video);
      // Empty is as unusable as absent: it would route to `/video/` and share
      // `divine.video/video/`. Same guard _sendCollaboratorInvites applies to
      // this field.
      final videoId = pendingUpload.videoId;
      final seriesEpisodeNotAdded = await _seriesEpisode.append(
        draft,
        publishedEvent,
        pubkey,
        videoId,
      );
      final notified = await _roomNotification.notify(
        draft,
        pubkey: publishedEvent?.pubkey ?? pubkey,
        kind:
            publishedEvent?.kind ??
            NIP71VideoKinds.getPreferredAddressableKind(),
        stableId: publishedEvent?.dTagValue ?? videoId,
      );
      return PublishSuccess(
        stableId: (videoId == null || videoId.isEmpty) ? null : videoId,
        // The publisher records the signed event's id on the upload once the
        // relay confirms it.
        eventId:
            publishedEvent?.id ??
            uploadManager.getUpload(pendingUpload.id)?.nostrEventId,
        signedEventBody: signedBody,
        inviteWarnings: inviteWarnings,
        audioReuseDegraded: audioReuseDegraded,
        // Only a kept copy can retry the room's update; an unkept one is
        // still saved as publishing and must go with the source draft.
        collabRoomNotificationPending: recorded && !notified,
        seriesEpisodeNotAdded: seriesEpisodeNotAdded,
      );
    } catch (e, stackTrace) {
      return _handleUploadError(e, stackTrace, draft);
    }
  }

  /// The publish time a draft asks for, or null to post now.
  ///
  /// A time the relay would refuse as "not far enough in the future" — an
  /// upload that took longer than the lead, or a schedule resumed late — is
  /// posted immediately, which is what the relay's own sweep would have done.
  DateTime? _effectiveScheduledAt(DivineVideoDraft draft) {
    final scheduledAt = draft.scheduledAt;
    final repository = scheduledPostsRepository;
    if (scheduledAt == null || repository == null) return null;
    final lead = repository.config.directPublishLead;
    if (!scheduledAt.isAfter(DateTime.now().add(lead))) {
      Log.info(
        'Scheduled time ${scheduledAt.toIso8601String()} is within '
        '${lead.inMinutes} min; posting now instead',
        category: .video,
      );
      return null;
    }
    return scheduledAt;
  }

  /// Closes the uploaded files and has the server keep the signed [event].
  Future<PublishResult> _keepPrivate(PendingUpload upload, Event event) async {
    final access = await privateVideosRepository!.keepUnposted(event);
    await uploadManager.updateUploadStatus(upload.id, UploadStatus.published);
    return PublishedPrivately(
      fileLinkStillWorks: access == HiddenFilesAccess.linkStillWorks,
    );
  }

  /// Stores the signed [event] with the [heldEvents] it points to and hands
  /// them to the relay's hold queue.
  Future<PublishResult> _scheduleSignedEvent({
    required DivineVideoDraft draft,
    required PendingUpload upload,
    required Event event,
    required List<HeldPostEvent> heldEvents,
    required DateTime publishAt,
    required bool audioReuseDegraded,
  }) async {
    final repository = scheduledPostsRepository!;
    await repository.enqueue(
      event: event,
      draftId: draft.id,
      uploadId: upload.id,
      expireAfterSecs: draft.expireTime?.inSeconds,
      heldEvents: heldEvents,
    );
    final submit = await repository.submit(event.id);
    switch (submit.outcome) {
      case ScheduledPostSubmitOutcome.submitted:
        Log.info('📝 Scheduled ${event.id} for $publishAt', category: .video);
        return PublishScheduled(
          eventId: event.id,
          publishAt: publishAt,
          submitted: true,
          audioReuseDegraded: audioReuseDegraded,
        );
      case ScheduledPostSubmitOutcome.retryLater:
        Log.warning(
          '📝 Relay hold queue unreachable; keeping ${event.id} for a later '
          'hand-off (${submit.message})',
          category: .video,
        );
        return PublishScheduled(
          eventId: event.id,
          publishAt: publishAt,
          submitted: false,
          audioReuseDegraded: audioReuseDegraded,
        );
      case ScheduledPostSubmitOutcome.rejected:
        Log.error(
          '❌ Relay refused to schedule ${event.id}: ${submit.message}',
          category: .video,
        );
        await repository.delete(event.id);
        return const PublishError(PublishErrorKind.scheduleRejected);
    }
  }

  /// Uploads the VTT to Blossom and publishes the Kind 39307 subtitle event
  /// for [track], returning the `text-track` refs for the video event.
  ///
  /// With [isPrivate] no event is published: it would show the words of the
  /// video to everyone.
  ///
  /// For a post scheduled at [scheduledAt] the event is signed for that time
  /// and handed to [onHeld] instead of being published.
  ///
  /// Captions are best-effort: any failure logs a warning and returns the
  /// refs collected so far (possibly empty) so the video publish proceeds
  /// without captions rather than failing.
  Future<List<String>> _publishSubtitleAssets(
    CaptionTrack track,
    PendingUpload upload, {
    required bool isPrivate,
    required DateTime? scheduledAt,
    required void Function(Event event) onHeld,
  }) async {
    try {
      final vineId = upload.videoId;
      if (vineId == null || vineId.isEmpty) return const [];

      // Timeline edits can reorder or overlap cues; WebVTT expects cues in
      // start order, so sort before serializing.
      final vtt = SubtitleService.generateVtt(
        [for (final cue in track.cues) cue.toSubtitleCue()]
          ..sort((a, b) => a.start.compareTo(b.start)),
        burnedIn: track.burnIn,
      );
      final result = await blossomService
          .uploadSubtitleVtt(bytes: Uint8List.fromList(utf8.encode(vtt)))
          .timeout(_subtitlePublishTimeout);
      final blossomUrl = result.url;
      if (!result.success || blossomUrl == null) {
        Log.warning(
          '⚠️ Caption VTT upload failed - publishing without captions: '
          '${result.errorMessage}',
          category: LogCategory.video,
        );
        return const [];
      }
      if (isPrivate) return [blossomUrl];

      try {
        Event? signedForLater;
        final coordsRef = await videoEventPublisher
            .publishSubtitleTrack(
              vineId: vineId,
              vttContent: vtt,
              blossomUrl: blossomUrl,
              lang: _languageCode(track.languageTag),
              createdAt: scheduledAt == null
                  ? null
                  : scheduledAt.millisecondsSinceEpoch ~/ 1000,
              onScheduledEventSigned: scheduledAt == null
                  ? null
                  : (event) => signedForLater = event,
            )
            .timeout(_subtitlePublishTimeout);
        if (signedForLater case final event?) onHeld(event);
        return [blossomUrl, ?coordsRef];
      } on TimeoutException catch (e) {
        Log.warning(
          '⚠️ Subtitle event publish timed out - publishing with direct '
          'VTT URL: $e',
          category: LogCategory.video,
        );
        return [blossomUrl];
      } catch (e, stackTrace) {
        Log.error(
          'Subtitle event publish failed - publishing with direct VTT URL',
          category: LogCategory.video,
          error: e,
          stackTrace: stackTrace,
        );
        return [blossomUrl];
      }
    } on TimeoutException catch (e) {
      Log.warning(
        '⚠️ Caption VTT upload timed out - publishing without captions: $e',
        category: LogCategory.video,
      );
      return const [];
    } catch (e, stackTrace) {
      Log.error(
        'Caption VTT upload failed - publishing without captions',
        category: LogCategory.video,
        error: e,
        stackTrace: stackTrace,
      );
      return const [];
    }
  }

  /// `de-CH` -> `de`; text-track lang tags carry the bare language code.
  String _languageCode(String languageTag) => languageTag.split('-').first;

  /// The people the mention stickers in [credits] name, other than the
  /// creator and the collaborators, who carry their own `p` tags.
  Iterable<String> _stickerMentionedPubkeys(
    SocialStickerCredits credits, {
    required String currentUserPubkey,
    required Set<String> collaboratorPubkeys,
  }) {
    final self = currentUserPubkey.toLowerCase();
    return credits.mentionPubkeys.where(
      (pubkey) => pubkey != self && !collaboratorPubkeys.contains(pubkey),
    );
  }

  Future<List<String>> _resolveMentionedPubkeys(
    DivineVideoDraft draft, {
    required String currentUserPubkey,
    required Set<String> collaboratorPubkeys,
  }) async {
    final resolver = mentionResolutionService;
    if (resolver == null) return const [];

    final rawText = videoPublishMentionResolutionText(draft);
    final selectedMentions = draft.captionMentions
        .map(
          (mention) => MentionBinding(
            display: mention.display,
            pubkey: mention.pubkey,
            start: mention.start,
            end: mention.end,
          ),
        )
        .toList(growable: false);
    // A picked mention still needs resolving even if the caption no longer
    // reads as a typed one, so the `@` shortcut only applies with no bindings.
    if (!rawText.contains('@') && selectedMentions.isEmpty) return const [];

    try {
      final result = await resolver.resolveTextMentions(
        rawText: rawText,
        selectedMentions: selectedMentions,
        currentUserPubkey: currentUserPubkey,
      );
      return _excludeCollaboratorPubkeys(
        result.resolvedPubkeys,
        collaboratorPubkeys,
      );
    } catch (error) {
      Log.warning(
        'Mention resolution failed during video publish; continuing without mention tags: $error',
        category: .video,
      );
      return const [];
    }
  }

  Future<List<CollaboratorInviteWarning>> _sendCollaboratorInvites({
    required DivineVideoDraft draft,
    required PendingUpload upload,
    required String creatorPubkey,
    required Set<String> collaboratorPubkeys,
  }) async {
    final inviteService = collaboratorInviteService;
    final videoId = upload.videoId;
    if (inviteService == null ||
        collaboratorPubkeys.isEmpty ||
        videoId == null ||
        videoId.isEmpty) {
      return const [];
    }

    final videoKind = NIP71VideoKinds.getPreferredAddressableKind();
    final videoAddress = '$videoKind:$creatorPubkey:$videoId';
    final thumbnailUrl = _uploadedThumbnailUrl(upload);
    const relayHint = 'wss://relay.divine.video';

    try {
      final result = await inviteService.sendInvites(
        collaboratorPubkeys: collaboratorPubkeys,
        creatorPubkey: creatorPubkey,
        videoAddress: videoAddress,
        title: draft.title,
        thumbnailUrl: thumbnailUrl,
        relayHint: relayHint,
      );
      if (result.hasFailures) {
        final failures = result.results.entries
            .where(
              (entry) => !entry.value.success && !entry.value.retryablePending,
            )
            .map((entry) => '${entry.key}:${entry.value.error ?? "unknown"}')
            .join(', ');
        Log.error(
          'Some collaborator invites failed to send for '
          '$videoAddress (creator=${pubkeyForLogs(creatorPubkey)}): $failures',
          category: .video,
        );
      }
      return result.results.entries
          .where(
            (entry) => !entry.value.success && !entry.value.retryablePending,
          )
          .map(
            (entry) => CollaboratorInviteWarning(
              collaboratorPubkey: entry.key,
              creatorPubkey: creatorPubkey,
              videoAddress: videoAddress,
              title: draft.title,
              thumbnailUrl: thumbnailUrl,
              relayHint: relayHint,
              error: entry.value.error,
            ),
          )
          .toList(growable: false);
    } on Object catch (e, stackTrace) {
      Log.error(
        'Failed to send collaborator invites for $videoAddress '
        '(creator=${pubkeyForLogs(creatorPubkey)}): $e\n$stackTrace',
        category: .video,
      );
      return collaboratorPubkeys
          .map(
            (pubkey) => CollaboratorInviteWarning(
              collaboratorPubkey: pubkey,
              creatorPubkey: creatorPubkey,
              videoAddress: videoAddress,
              title: draft.title,
              thumbnailUrl: thumbnailUrl,
              relayHint: relayHint,
              error: e.toString(),
            ),
          )
          .toList(growable: false);
    }
  }

  String? _uploadedThumbnailUrl(PendingUpload upload) {
    final value = upload.thumbnailPath?.trim();
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    if (uri.scheme != 'https' && uri.scheme != 'http') return null;
    return value;
  }

  /// Gets existing upload from background ID, reuses a matching upload
  /// found by video path, or creates a new one carrying [hashtags].
  /// Returns null if upload creation fails.
  Future<PendingUpload?> _getOrCreateUpload(
    String pubkey,
    DivineVideoDraft draft, {
    required List<String> hashtags,
  }) async {
    final videoPath = await _resolveVideoPath(draft);
    Log.info(
      '📝 Publishing video: ${videoPath ?? '<pending>'}',
      category: .video,
    );

    // 1. Check in-memory ID (covers same-session retry)
    if (_backgroundUploadId != null) {
      final existingUpload = uploadManager.getUpload(_backgroundUploadId!);
      if (existingUpload != null &&
          existingUpload.localVideoPath == videoPath &&
          existingUpload.status == .readyToPublish) {
        Log.info(
          '📝 Using existing upload: ${existingUpload.id}',
          category: .video,
        );
        return _withCoverOf(draft, existingUpload);
      }
    }

    // 2. Search for reusable upload by video path (covers app restart)
    if (videoPath != null) {
      final reusable = uploadManager.findReusableUpload(videoPath);
      if (reusable != null) {
        Log.info(
          '📝 Reusing existing upload ${reusable.id} '
          '(status: ${reusable.status})',
          category: .video,
        );
        _backgroundUploadId = reusable.id;
        return _withCoverOf(
          draft,
          await _handleReusableUpload(reusable, draft),
        );
      }
    }

    // 3. Nothing reusable — start fresh
    return _startNewUpload(pubkey, draft, hashtags: hashtags);
  }

  /// Returns the reused [upload] with the cover of [draft].
  ///
  /// The creator can pick another cover after a failed post. The rendered
  /// video stays the same file, so its upload is found again, together with
  /// the cover it was sent with (#12746).
  Future<PendingUpload?> _withCoverOf(
    DivineVideoDraft draft,
    PendingUpload? upload,
  ) async {
    final cover = draft.thumbnailTimestamp;
    if (upload == null ||
        upload.status != .readyToPublish ||
        cover == null ||
        cover.inMilliseconds == upload.thumbnailTimestampMillis) {
      return upload;
    }
    return uploadManager.replaceCover(upload.id, cover);
  }

  /// Only a complete draft output can identify a reusable upload. Without
  /// a saved render, [DraftUploadMaterializer] merges multiple clips into
  /// a new file. An upload of the first source would omit the other clips.
  Future<String?> _resolveVideoPath(DivineVideoDraft draft) async {
    try {
      final rendered = draft.finalRenderedClip;
      if (rendered != null) {
        final path = await rendered.requireVideo.safeFilePath();
        if (File(path).existsSync()) return path;
      }
      if (draft.clips.length == 1 && !draft.clips.single.isStopMotion) {
        return await draft.clips.single.requireVideo.safeFilePath();
      }
    } catch (e) {
      Log.warning('⚠️ Could not resolve video path: $e', category: .video);
    }
    return null;
  }

  /// Handles a reusable upload found by video path.
  ///
  /// Depending on the upload's current status, either returns it directly
  /// (readyToPublish), waits for it (processing), or runs it again
  /// (uploading/retrying, or failed with resumable session).
  Future<PendingUpload?> _handleReusableUpload(
    PendingUpload upload,
    DivineVideoDraft draft,
  ) async {
    switch (upload.status) {
      case UploadStatus.readyToPublish:
        return upload;
      case UploadStatus.uploading:
      case UploadStatus.retrying:
        return _awaitReusedUpload(
          draft.id,
          upload.id,
          uploadManager.resumeInterruptedUpload(upload.id),
        );
      case UploadStatus.processing:
        final ok = await _pollUploadProgress(draft.id, upload.id);
        return ok ? uploadManager.getUpload(upload.id) : null;
      case UploadStatus.failed:
        // findReusableUpload guarantees a resumable session exists.
        return _awaitReusedUpload(
          draft.id,
          upload.id,
          uploadManager.retryUpload(upload.id),
        );
      case UploadStatus.pending:
      case UploadStatus.paused:
      case UploadStatus.published:
        return null;
    }
  }

  /// Reports the progress of [run], which uploads [uploadId] again, until it
  /// ends. Returns the finished upload, or null if it failed.
  ///
  /// Throws the error of [run] when the failure could not be saved. On a full
  /// phone the saved status then stays at `uploading` for good.
  Future<PendingUpload?> _awaitReusedUpload(
    String draftId,
    String uploadId,
    Future<void> run,
  ) async {
    var isRunning = true;
    // Ignored only until it is awaited below: the poll can end first.
    final ended = run.whenComplete(() => isRunning = false)..ignore();
    final ok = await _pollUploadProgress(
      draftId,
      uploadId,
      isRunning: () => isRunning,
    );
    if (ok) return uploadManager.getUpload(uploadId);
    if (!isRunning) await ended;
    return null;
  }

  /// Handles an active background upload.
  /// Returns [PublishError] if there was an error, null to continue.
  Future<PublishError?> _handleActiveUpload(
    DivineVideoDraft draft,
    String uploadId,
  ) async {
    // A previous publish can still refer to a source clip the creator has
    // since combined with other clips. Don't wait on or reuse that transfer.
    final videoPath = await _resolveVideoPath(draft);
    final upload = uploadManager.getUpload(uploadId);
    if (upload == null || upload.localVideoPath != videoPath) {
      _backgroundUploadId = null;
      return null;
    }

    Log.debug(
      '📤 Checking active upload: ${upload.id}, status: ${upload.status}',
      category: .video,
    );

    // If already ready, continue
    if (upload.status == .readyToPublish) return null;

    // If failed, return error
    if (upload.status == .failed) {
      _backgroundUploadId = null; // Clear failed upload ID
      return _publishErrorFor(upload.errorMessage ?? 'Upload failed');
    }

    // Wait for upload to complete
    if (upload.status == .uploading || upload.status == .processing) {
      final result = await _pollUploadProgress(draft.id, upload.id);
      if (!result) {
        final failedUpload = uploadManager.getUpload(upload.id);
        _backgroundUploadId = null; // Clear failed upload ID
        return _publishErrorFor(failedUpload?.errorMessage ?? 'Upload failed');
      }
    }

    return null;
  }

  /// Polls upload progress until complete or failed.
  /// Returns true if upload succeeded, false if failed.
  ///
  /// Also returns false once [isRunning] says that the upload ended without a
  /// saved result.
  Future<bool> _pollUploadProgress(
    String draftId,
    String uploadId, {
    bool Function()? isRunning,
  }) async {
    final upload = uploadManager.getUpload(uploadId);
    if (upload == null) return false;

    _reportUploadProgress(draftId, upload.uploadProgress ?? 0.0);

    switch (upload.status) {
      case .readyToPublish:
      case .published:
        return true;
      case .failed:
        // While the upload runs, this may be a failure that is still being
        // saved, and on a full phone that does not succeed.
        if (isRunning?.call() != true) return false;
      // Terminal, not a poll state. `paused` is a tombstone enum value that no
      // shipped code path writes (#6935). Polling it would loop here forever:
      // this method recurses with no timeout or iteration cap, and none of its
      // call sites wrap it in a timeout.
      case .paused:
        return false;
      case .uploading:
      case .pending:
      case .retrying:
        if (isRunning?.call() == false) return false;
      case .processing:
        // The upload has ended and the server still prepares the video, so
        // [isRunning] says nothing here.
        break;
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return _pollUploadProgress(draftId, uploadId, isRunning: isRunning);
  }

  /// Starts a new upload and polls for progress until completion.
  /// Returns the upload if successful, null if failed.
  Future<PendingUpload?> _startNewUpload(
    String pubkey,
    DivineVideoDraft draft, {
    required List<String> hashtags,
  }) async {
    // Ensure upload manager is initialized
    if (!uploadManager.isInitialized) {
      Log.info('📝 Initializing upload manager...', category: .video);
      await uploadManager.initialize();
    }

    Log.info('📝 Starting upload to Blossom...', category: .video);
    _logProofModeStatus(draft);

    final materialized = await _draftMaterializer.materialize(
      draft: draft,
      unfinishedUploads: uploadManager.unfinishedUploadsOfAllOwners,
    );

    final pendingUpload = await uploadManager.startUpload(
      videoFile: materialized.videoFile,
      nostrPubkey: pubkey,
      title: draft.title,
      description: draft.description,
      hashtags: hashtags,
      videoWidth: materialized.videoWidth,
      videoHeight: materialized.videoHeight,
      videoDuration: materialized.videoDuration,
      proofManifestJson: draft.proofManifestJson,
      thumbnailTimestamp: draft.thumbnailTimestamp,
      onProgress: (value) => _reportUploadProgress(draft.id, value),
    );
    uploadManager.registerTransientRenderPaths(
      pendingUpload.id,
      materialized.transientRenderPaths,
    );
    _backgroundUploadId = pendingUpload.id;

    // Poll for progress
    final success = await _pollUploadProgress(draft.id, pendingUpload.id);
    if (!success) return null;

    return uploadManager.getUpload(pendingUpload.id);
  }

  /// Logs ProofMode attestation status for debugging.
  void _logProofModeStatus(DivineVideoDraft draft) {
    final hasProofMode = draft.hasProofMode;
    final nativeProof = draft.nativeProof;

    Log.info(
      '📜 ProofMode: $hasProofMode, '
      'nativeProof: ${nativeProof != null ? "present" : "null"}',
      category: .video,
    );

    if (hasProofMode && nativeProof == null) {
      Log.error('📜 ProofMode deserialization failed!', category: .video);
    }
  }

  /// Handles upload errors by logging, updating draft status, and returning
  /// a user-friendly message.
  Future<PublishError> _handleUploadError(
    Object? e,
    StackTrace stackTrace,
    DivineVideoDraft draft,
  ) async {
    _backgroundUploadId = null;
    Log.error('📝 Publish failed: $e\n$stackTrace', category: .video);

    final publishError = await _publishErrorFor(e);

    // Save failed state to draft. Persist the classified kind (not the raw
    // exception string) so an interrupted-draft resume re-localizes correctly
    // and never surfaces a raw exception dump to the user.
    try {
      final failedDraft = draft.copyWith(
        publishStatus: .failed,
        publishError: publishError.toPersistedString(),
        publishAttempts: draft.publishAttempts + 1,
      );
      await draftService.saveDraft(failedDraft);
    } catch (saveError) {
      Log.error('📝 Failed to save error state: $saveError', category: .video);
    }

    return publishError;
  }

  /// Classifies [e] and builds the corresponding [PublishError].
  Future<PublishError> _publishErrorFor(Object? e) async {
    final classified = await _classifyError(e);
    return PublishError(
      classified.kind,
      serverName: classified.serverName,
      rawFallback: classified.rawFallback,
    );
  }

  /// Classifies a technical error into a stable [PublishErrorKind] (plus a
  /// `serverName` for the server-related kinds) so the UI can localize it.
  ///
  /// Known categories — including the upload manager's already-rendered
  /// English sentences — are mapped to a kind first, so a persisted failure
  /// re-localizes in the reader's locale on resume. `rawFallback` is reserved
  /// for genuinely unknown/legacy upstream text (a user-friendly sentence we
  /// don't recognize), which the UI renders verbatim.
  Future<({PublishErrorKind kind, String? serverName, String? rawFallback})>
  _classifyError(Object? e) async {
    // Typed refusals are classified by type, before the substring matcher can
    // read an HTTP status out of the Nostr id their message carries.
    final typed = classifyPublishErrorObject(e);
    if (typed != null) {
      return (kind: typed, serverName: null, rawFallback: null);
    }

    final raw = e.toString();

    final matched = classifyPublishErrorMessage(raw);
    if (matched != null) {
      final serverName = _serverNameKinds.contains(matched)
          ? await _resolveServerName()
          : null;
      return (kind: matched, serverName: serverName, rawFallback: null);
    }

    // No known category matched. Reserve `rawFallback` for genuinely
    // user-friendly upstream text (a sentence, not a class/stack dump) so an
    // unrecognized message still renders verbatim instead of a generic line.
    final stripped = raw.replaceFirst(RegExp(r'^Exception:\s*'), '');
    if (stripped != raw || e is String) {
      final clean = (e is String ? raw : stripped).trim();
      if (clean.isNotEmpty &&
          clean.contains('.') &&
          !clean.contains('Exception') &&
          !clean.contains('#0 ')) {
        return (
          kind: PublishErrorKind.generic,
          serverName: null,
          rawFallback: clean,
        );
      }
    }

    return (
      kind: PublishErrorKind.generic,
      serverName: null,
      rawFallback: null,
    );
  }

  /// Kinds that interpolate the media-server host into their localized copy.
  static const Set<PublishErrorKind> _serverNameKinds = {
    PublishErrorKind.serverNotFound,
    PublishErrorKind.serverInternalError,
    PublishErrorKind.serverDown,
  };

  /// Resolves the current media-server host for the server-related kinds.
  Future<String?> _resolveServerName() async {
    try {
      final serverUrl = await blossomService.getBlossomServer();
      if (serverUrl != null && serverUrl.isNotEmpty) {
        return Uri.tryParse(serverUrl)?.host ?? serverUrl;
      }
    } catch (_) {
      // Intentional no-op: the host only decorates an error message. Falling
      // through to null uses the localized unknown-server fallback, which is
      // strictly better than replacing a real publish failure with a failure
      // to look up its server name.
    }
    return null;
  }
}

List<String> _excludeCollaboratorPubkeys(
  Iterable<String> pubkeys,
  Iterable<String> collaboratorPubkeys,
) {
  final collaborators = collaboratorPubkeys
      .map(normalizeToHex)
      .whereType<String>()
      .where(NostrKeyUtils.isValidKey)
      .toSet();
  final seen = <String>{};
  final result = <String>[];

  for (final pubkey in pubkeys) {
    final hex = normalizeToHex(pubkey);
    if (hex == null || !NostrKeyUtils.isValidKey(hex)) continue;
    if (collaborators.contains(hex) || !seen.add(hex)) continue;
    result.add(hex);
  }

  return result;
}
