// ABOUTME: Service for publishing videos to Nostr with upload management
// ABOUTME: Handles video upload to Blossom servers, retry logic, and Nostr event creation

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:meta/meta.dart';
import 'package:models/models.dart' show VideoStickerKind, VideoStickerRegion;
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/extensions/draft_audio_tracks_extensions.dart';
import 'package:openvine/extensions/draft_content_warning_extensions.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/caption_track.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/models/video_publish/video_publish_state.dart';
import 'package:openvine/repositories/scheduled_posts_repository.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/language_preference_service.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart'
    show DraftOverlayRestoreException;
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_publish/draft_caption_track.dart';
import 'package:openvine/services/video_publish/draft_publish_metadata_guard.dart';
import 'package:openvine/services/video_publish/draft_upload_materializer.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/services/video_publish/publish_timeline.dart';
import 'package:openvine/services/video_publish/published_room_notification.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';
import 'package:openvine/services/video_publish/series_parts_publish.dart';
import 'package:openvine/utils/collaborator_tags.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:rsvp_repository/rsvp_repository.dart'
    show RsvpRestrictedException;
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
       _seriesEpisode = PublishedSeriesEpisode(append: appendToSeries),
       _seriesParts = SeriesPartsPublish(
         drafts: draftService,
         onProgress: onProgressChanged,
         cut: cutSeriesPart,
         addEpisode: PublishedSeriesEpisode(append: appendToSeries).addAgain,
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
  /// whichever way it ends.
  ///
  /// A successful publish does *not* delete the draft. Reclaiming the draft
  /// row and its unreferenced media is `BackgroundPublishBloc`'s job
  /// (`_deletePublishedDrafts`), which runs after the success state is emitted
  /// — the video is already live at that point, so making the caller wait on
  /// garbage collection only delays the UI (#6548). The bloc also deletes the
  /// source draft this publish copy came from, which this service never saw.
  Future<PublishResult> publishVideo({required DivineVideoDraft draft}) async {
    if (draft.publishStatus == PublishStatus.published) {
      return _roomNotification.recover(draft);
    }
    if (draft.postsAsSeries) {
      // Background retries enter here without the form's feature gate. A
      // disabled series must keep its draft, not publish standalone parts.
      if (!_seriesEpisode.includes(draft)) {
        Log.warning(
          'Series publishing is unavailable for draft ${draft.id}',
          category: LogCategory.video,
        );
        return const PublishError(PublishErrorKind.generic);
      }
      return _seriesParts.publish(draft, (part) {
        _backgroundUploadId = null; // Each part uploads a file of its own.
        return publishVideo(draft: part);
      });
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
          PublishScheduled() => 'scheduled',
          PublishError(:final kind) => 'error:${kind.name}',
          null => 'threw',
        },
      );
    }
  }

  Future<PublishResult> _publishVideo({
    required DivineVideoDraft originalDraft,
    required PublishTimeline timeline,
  }) async {
    var draft = originalDraft;
    // Neither a Together post nor a series episode can wait: its room is told,
    // and its series extended, when the video goes out. A timed post is signed
    // now, so it would carry its series tag without ever being added (#8105).
    if (draft.scheduledAt != null &&
        (draft.collabRoomId != null || _seriesEpisode.includes(draft))) {
      return const PublishError(PublishErrorKind.scheduleRejected);
    }
    // An account switch while the upload was in flight leaves the previous
    // account's draft reachable from this session. Publishing it would sign the
    // video with the wrong identity, and the `publishing` save below would
    // reassign the draft's owner on the way — so bail out before either.
    if (await draftService.isDraftOwnedByAnotherAccount(draft.id)) {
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
      // Validated storage loads clear old renders but retain their version.
      // Startup retries enter here directly, bypassing the editor/provider's
      // render step. Rebuild before looking up an upload by its old file path.
      if (draft.finalRenderVersion !=
          DivineVideoDraft.currentFinalRenderVersion) {
        _backgroundUploadId = null;
        final render = rerenderDraft;
        if (render == null) {
          throw StateError(
            'A legacy draft requires a fresh render before upload',
          );
        }
        // Rendering can outlive an account switch. Neither a successful
        // render nor its error handler may save/upload under the new account.
        final renderPubkey = authService.currentPublicKeyHex;
        try {
          draft = await render(draft);
        } catch (_) {
          if (authService.currentPublicKeyHex != renderPubkey) {
            return const PublishError(PublishErrorKind.accountChanged);
          }
          rethrow;
        }
        if (authService.currentPublicKeyHex != renderPubkey) {
          return const PublishError(PublishErrorKind.accountChanged);
        }
        if (draft.finalRenderedClip == null || draft.hasStaleFinalRender) {
          throw StateError(
            'Draft re-render did not produce a current final render',
          );
        }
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
      if (_backgroundUploadId != null) {
        final error = await _handleActiveUpload(draft.id);
        if (error != null) return error;
      }

      final publishing = draft.copyWith(publishStatus: .publishing);
      await draftService.saveDraft(publishing);

      // Log-only: prefer the rendered clip (a stop-motion draft's clips.first
      // is a frames-only clip whose mp4 lives in finalRenderedClip). The real
      // upload-path resolution happens in _getOrCreateUpload.
      final videoPath = await _resolveVideoPath(draft);
      Log.info(
        '📝 Publishing video: ${videoPath ?? '<pending>'}',
        category: .video,
      );

      // Verify user is fully authenticated
      if (!authService.isAuthenticated) {
        Log.warning(
          '⚠️ User not authenticated, cannot publish',
          category: .video,
        );
        _backgroundUploadId = null;
        return const PublishError(PublishErrorKind.notSignedIn);
      }
      final pubkey = authService.currentPublicKeyHex!;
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

      final captionTrack = draftCaptionTrack(draft);
      final textTrackRefs = captionTrack != null
          ? await timeline.measure(
              PublishPhases.subtitles,
              () => _publishSubtitleAssets(captionTrack, pendingUpload),
            )
          : const <String>[];

      _seriesParts.report(draftId: draft.id, progress: _progressAfterMetadata);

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

      var audioReuseDegraded = false;
      final scheduledAt = _effectiveScheduledAt(draft);
      final expireTime = draft.expireTime;
      Event? scheduledEvent;
      Event? publishedEvent;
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
          stickerRegions: _publishedStickerRegions(draft),
          // Published ahead of the video, whose poll sticker then points to it.
          poll: stickerCredits.poll,
          // Likewise for the calendar event an RSVP sticker points to.
          calendarEvent: stickerCredits.calendarEvent,
          inspiredByAddressableId: draft.inspiredByVideo?.addressableId,
          inspiredByRelayUrl: draft.inspiredByVideo?.relayUrl,
          inspiredByNpubs: draft.inspiredByNpubs,
          clipSourceCredits: draft.clipSourceCredits,
          seriesCoordinate: seriesCoordinate,
          selectedAudio: draft.selectedSound,
          creditedSounds: draft.editorAudioTracks,
          audioShareAttribution: draft.audioShareAttribution,
          selectedAudioEventId: draft.selectedSound?.id,
          selectedAudioRelay: draft.selectedSound?.sourceVideoRelay,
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
              : (event) => scheduledEvent = event,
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

      if (scheduledAt != null) {
        // The publisher hands a scheduled event over before it returns true.
        // Without it nothing was broadcast or queued, and carrying on would
        // report the post live and let the caller delete its draft; failing
        // keeps the draft for a retry.
        final signedForLater = scheduledEvent!;
        // Collaborator invites link to the live video, so they go out when
        // the post does, from the scheduled-post coordinator.
        final result = await timeline.measure(
          PublishPhases.schedule,
          () => _scheduleSignedEvent(
            draft: draft,
            upload: pendingUpload,
            event: signedForLater,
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

  /// Stores the signed [event] and hands it to the relay's hold queue.
  Future<PublishResult> _scheduleSignedEvent({
    required DivineVideoDraft draft,
    required PendingUpload upload,
    required Event event,
    required DateTime publishAt,
    required bool audioReuseDegraded,
  }) async {
    final repository = scheduledPostsRepository!;
    await repository.enqueue(
      event: event,
      draftId: draft.id,
      uploadId: upload.id,
      expireAfterSecs: draft.expireTime?.inSeconds,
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
  /// Captions are best-effort: any failure logs a warning and returns the
  /// refs collected so far (possibly empty) so the video publish proceeds
  /// without captions rather than failing.
  Future<List<String>> _publishSubtitleAssets(
    CaptionTrack track,
    PendingUpload upload,
  ) async {
    try {
      final vineId = upload.videoId;
      if (vineId == null || vineId.isEmpty) return const [];

      // Timeline edits can reorder or overlap cues; WebVTT expects cues in
      // start order, so sort before serializing.
      final vtt = SubtitleService.generateVtt(
        [for (final cue in track.cues) cue.toSubtitleCue()]
          ..sort((a, b) => a.start.compareTo(b.start)),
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

      try {
        final coordsRef = await videoEventPublisher
            .publishSubtitleTrack(
              vineId: vineId,
              vttContent: vtt,
              blossomUrl: blossomUrl,
              lang: _languageCode(track.languageTag),
            )
            .timeout(_subtitlePublishTimeout);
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

  /// The stickers of [draft]'s final render a viewer can tap, without a
  /// sound sticker that names no sound of its own and credits a sound other
  /// than the one the video points to: a tap on it opens the video's sound.
  /// A reply sticker is kept only on a video published as a reply to what it
  /// shows, which a viewer's tap opens through the video's reply tags.
  List<VideoStickerRegion> _publishedStickerRegions(DivineVideoDraft draft) {
    final sound = draft.selectedSound;
    final repliesTo = draft.videoReplyContext?.replyToEventId.toLowerCase();
    return [
      for (final region
          in draft.finalRenderedClip?.stickerRegions ??
              const <VideoStickerRegion>[])
        if (switch (region.kind) {
          VideoStickerKind.sound =>
            region.target.isNotEmpty ||
                (sound != null &&
                    SocialStickerData.regionCreditsSound(region, sound)),
          VideoStickerKind.reply => region.target == repliesTo,
          _ => true,
        })
          region,
    ];
  }

  Future<List<String>> _resolveMentionedPubkeys(
    DivineVideoDraft draft, {
    required String currentUserPubkey,
    required Set<String> collaboratorPubkeys,
  }) async {
    final resolver = mentionResolutionService;
    if (resolver == null) return const [];

    final rawText = _videoPublishMentionResolutionText(draft);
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
    // 1. Check in-memory ID (covers same-session retry)
    if (_backgroundUploadId != null) {
      final existingUpload = uploadManager.getUpload(_backgroundUploadId!);
      if (existingUpload != null && existingUpload.status == .readyToPublish) {
        Log.info(
          '📝 Using existing upload: ${existingUpload.id}',
          category: .video,
        );
        return existingUpload;
      }
    }

    // 2. Search for reusable upload by video path (covers app restart)
    final videoPath = await _resolveVideoPath(draft);
    if (videoPath != null) {
      final reusable = uploadManager.findReusableUpload(videoPath);
      if (reusable != null) {
        Log.info(
          '📝 Reusing existing upload ${reusable.id} '
          '(status: ${reusable.status})',
          category: .video,
        );
        _backgroundUploadId = reusable.id;
        return _handleReusableUpload(reusable, draft);
      }
    }

    // 3. Nothing reusable — start fresh
    return _startNewUpload(pubkey, draft, hashtags: hashtags);
  }

  /// Resolves the video file path from a draft, mirroring the materializer.
  ///
  /// Note: when `finalRenderedClip` is absent and the draft has multiple
  /// clips, this returns the first source clip path. However,
  /// [DraftUploadMaterializer] merges multiple clips into a temp file at a
  /// different path, so [findReusableUpload] will not
  /// match in that case. The caller falls through to a new upload, which
  /// is the correct behavior since the merged file is ephemeral.
  Future<String?> _resolveVideoPath(DivineVideoDraft draft) async {
    try {
      final rendered = draft.finalRenderedClip;
      if (rendered != null) {
        final path = await rendered.requireVideo.safeFilePath();
        if (File(path).existsSync()) return path;
      }
      if (draft.clips.isNotEmpty) {
        return await draft.clips.first.requireVideo.safeFilePath();
      }
    } catch (e) {
      Log.warning('⚠️ Could not resolve video path: $e', category: .video);
    }
    return null;
  }

  /// Handles a reusable upload found by video path.
  ///
  /// Depending on the upload's current status, either returns it directly
  /// (readyToPublish), kicks it off and polls (uploading/retrying), or
  /// retries it (failed with resumable session).
  Future<PendingUpload?> _handleReusableUpload(
    PendingUpload upload,
    DivineVideoDraft draft,
  ) async {
    switch (upload.status) {
      case UploadStatus.readyToPublish:
        return upload;
      case UploadStatus.uploading:
      case UploadStatus.retrying:
        uploadManager.resumeInterruptedUpload(upload.id);
        final ok = await _pollUploadProgress(draft.id, upload.id);
        return ok ? uploadManager.getUpload(upload.id) : null;
      case UploadStatus.processing:
        final ok = await _pollUploadProgress(draft.id, upload.id);
        return ok ? uploadManager.getUpload(upload.id) : null;
      case UploadStatus.failed:
        // findReusableUpload guarantees a resumable session exists.
        // Don't await — let the retry run in the background so
        // _pollUploadProgress can report progress to the UI.
        unawaited(uploadManager.retryUpload(upload.id));
        final ok = await _pollUploadProgress(draft.id, upload.id);
        return ok ? uploadManager.getUpload(upload.id) : null;
      case UploadStatus.pending:
      case UploadStatus.paused:
      case UploadStatus.published:
        return null;
    }
  }

  /// Handles an active background upload.
  /// Returns [PublishError] if there was an error, null to continue.
  Future<PublishError?> _handleActiveUpload(String draftId) async {
    final upload = uploadManager.getUpload(_backgroundUploadId!);
    if (upload == null) return null;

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
      final result = await _pollUploadProgress(draftId, _backgroundUploadId!);
      if (!result) {
        final failedUpload = uploadManager.getUpload(_backgroundUploadId!);
        _backgroundUploadId = null; // Clear failed upload ID
        return _publishErrorFor(failedUpload?.errorMessage ?? 'Upload failed');
      }
    }

    return null;
  }

  /// Polls upload progress until complete or failed.
  /// Returns true if upload succeeded, false if failed.
  Future<bool> _pollUploadProgress(String draftId, String uploadId) async {
    final upload = uploadManager.getUpload(uploadId);
    if (upload == null) return false;

    _reportUploadProgress(draftId, upload.uploadProgress ?? 0.0);

    switch (upload.status) {
      case .readyToPublish:
      case .published:
        return true;
      case .failed:
        return false;
      // Terminal, not a poll state. `paused` is a tombstone enum value that no
      // shipped code path writes (#6935). Polling it would loop here forever:
      // this method recurses with no timeout or iteration cap, and none of its
      // call sites wrap it in a timeout.
      case .paused:
        return false;
      case .uploading:
      case .processing:
      case .pending:
      case .retrying:
        await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return _pollUploadProgress(draftId, uploadId);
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
      pendingUploads: uploadManager.pendingUploads,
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

  /// Maps a typed publish refusal to its [PublishErrorKind], or null when [e]
  /// is not one.
  ///
  /// These are deliberate refusals rather than transport failures, so they are
  /// matched on type and must be consulted *before*
  /// [classifyPublishErrorMessage].
  ///
  /// The precedence is load-bearing: a refusal's message interpolates a
  /// 64-character hex Nostr id, and hex digits include every digit the
  /// matcher reads as an HTTP status — `404` becomes `serverNotFound`, `500`
  /// `serverInternalError`, `502` and `503` `serverDown`, `401`
  /// `notSignedIn`, `403` `forbidden`, `413` `fileTooLarge`, `429`
  /// `rateLimited`. Roughly one id in nine hits one of them, and
  /// `serverNotFound` even names the Blossom host in the copy.
  @visibleForTesting
  static PublishErrorKind? classifyPublishErrorObject(Object? e) {
    if (e is AccountRestrictedPublishException) {
      return PublishErrorKind.accountRestricted;
    }
    if (e is AudioReuseNotPermittedException) {
      return PublishErrorKind.audioReuseNotPermitted;
    }
    if (e is RsvpRestrictedException) {
      return PublishErrorKind.rsvpStickerRestricted;
    }
    if (e is DraftOverlayRestoreException) {
      // The draft has to be opened in the editor; a plain retry reads the
      // same history again.
      return PublishErrorKind.overlaysUnavailable;
    }
    if (e is ScheduledSignatureTimestampException) {
      // The media is up and the event is signed for the wrong moment: not a
      // transport failure, and not something a plain retry fixes. The user
      // picks another time or posts now (#3538).
      return PublishErrorKind.scheduleRejected;
    }
    return null;
  }

  /// Maps a technical error string to a stable [PublishErrorKind], or null
  /// when no known category matches.
  ///
  /// Handles both raw exception text and the upload manager's already-rendered
  /// user-friendly sentences (e.g. "No internet connection. …"), so a failure
  /// surfaced through [UploadManager] re-localizes instead of being passed
  /// through as English `rawFallback`.
  ///
  /// The upload-manager sentence substrings must stay in sync with
  /// [UploadProgressReporter.userFriendlyErrorMessage]; the drift guard in
  /// `publish_error_classification_test.dart` fails loudly if that copy
  /// changes.
  @visibleForTesting
  static PublishErrorKind? classifyPublishErrorMessage(String error) {
    final errorString = error.toLowerCase();

    // Network / connectivity
    if (errorString.contains('socketexception') ||
        errorString.contains('network is unreachable') ||
        errorString.contains('no address associated') ||
        errorString.contains('failed host lookup') ||
        errorString.contains('no internet connection')) {
      return PublishErrorKind.noInternet;
    }
    if (errorString.contains('connection refused') ||
        errorString.contains('connection reset') ||
        errorString.contains('connection closed') ||
        errorString.contains('network error') ||
        errorString.contains('could not reach')) {
      return PublishErrorKind.serverUnreachable;
    }
    if (errorString.contains('session expired') ||
        errorString.contains('session is no longer available')) {
      return PublishErrorKind.uploadSessionExpired;
    }
    if (errorString.contains('timeout') || errorString.contains('timed out')) {
      return PublishErrorKind.timeout;
    }

    // TLS / certificate
    if (errorString.contains('certificate') ||
        errorString.contains('handshake') ||
        errorString.contains('ssl') ||
        errorString.contains('tls')) {
      return PublishErrorKind.tls;
    }

    // Server errors
    if (errorString.contains('404') || errorString.contains('not_found')) {
      return PublishErrorKind.serverNotFound;
    }
    if (errorString.contains('413') ||
        errorString.contains('payload too large') ||
        errorString.contains('too large')) {
      return PublishErrorKind.fileTooLarge;
    }
    if (errorString.contains('429') ||
        errorString.contains('too many uploads') ||
        errorString.contains('rate limit')) {
      return PublishErrorKind.rateLimited;
    }
    if (errorString.contains('500') ||
        errorString.contains('internal server error') ||
        errorString.contains('server encountered an error')) {
      return PublishErrorKind.serverInternalError;
    }
    if (errorString.contains('502') ||
        errorString.contains('503') ||
        errorString.contains('bad gateway') ||
        errorString.contains('service unavailable') ||
        errorString.contains('temporarily unavailable')) {
      return PublishErrorKind.serverDown;
    }

    // Auth / permissions
    if (errorString.contains('not authenticated') ||
        errorString.contains('unauthorized') ||
        errorString.contains('authentication failed') ||
        errorString.contains('401')) {
      return PublishErrorKind.notSignedIn;
    }
    if (errorString.contains('403') || errorString.contains('forbidden')) {
      return PublishErrorKind.forbidden;
    }
    if (errorString.contains('permission denied') ||
        errorString.contains('permission_denied')) {
      return PublishErrorKind.permissionDenied;
    }

    // Local file / device resources
    if (errorString.contains('no such file') ||
        errorString.contains('file not found') ||
        errorString.contains('pathnotfoundexception')) {
      return PublishErrorKind.fileNotFound;
    }
    if (errorString.contains('storage') ||
        errorString.contains('no space') ||
        errorString.contains('disk full')) {
      return PublishErrorKind.lowStorage;
    }
    if (errorString.contains('not enough memory') ||
        errorString.contains('out of memory') ||
        errorString.contains('outofmemory')) {
      return PublishErrorKind.outOfMemory;
    }

    if (errorString.contains('thumbnail upload failed')) {
      return PublishErrorKind.thumbnailFailed;
    }

    // Nostr event publish
    if (errorString.contains('failed to publish nostr event') ||
        errorString.contains('relay')) {
      return PublishErrorKind.nostrPublishFailed;
    }

    // Upload-manager generic fallbacks (CLIENT_ERROR / default UNKNOWN) —
    // localize as generic rather than passing the English sentence through.
    if (errorString.contains('upload request failed') ||
        errorString.contains('upload failed. please check')) {
      return PublishErrorKind.generic;
    }

    return null;
  }
}

String _videoPublishMentionResolutionText(DivineVideoDraft draft) {
  return [
    draft.description,
    ..._extractVideoPublishTextOverlayStrings(draft.editorStateHistory),
  ].where((text) => text.trim().isNotEmpty).join('\n');
}

List<String> _extractVideoPublishTextOverlayStrings(
  Map<String, dynamic> editorStateHistory,
) {
  final overlays = <String>{};
  if (editorStateHistory.isEmpty) return const [];

  final references = _mapReferences(editorStateHistory['references']);
  final history = editorStateHistory['history'];
  if (history is! Iterable) return const [];

  final historyItems = history.toList();
  final position = editorStateHistory['position'];
  if (position == -1) return const [];

  final currentIndex =
      position is int && position >= 0 && position < historyItems.length
      ? position
      : historyItems.length - 1;
  if (currentIndex < 0) return const [];

  final currentHistoryItem = historyItems[currentIndex];
  if (currentHistoryItem is! Map) return const [];

  final layers = currentHistoryItem['layers'];
  if (layers is! Iterable) return const [];

  for (final rawLayer in layers) {
    if (rawLayer is! Map) continue;
    final layer = Map<String, dynamic>.from(rawLayer);
    final id = layer['id'];
    final mergedLayer = id is String
        ? <String, dynamic>{...?references[id], ...layer}
        : layer;

    final type = mergedLayer['type'];
    final text = mergedLayer['text'];
    if ((type == null || type == 'text') &&
        text is String &&
        text.trim().isNotEmpty) {
      overlays.add(text);
    }
  }

  return overlays.toList();
}

Map<String, Map<String, dynamic>> _mapReferences(Object? rawReferences) {
  if (rawReferences is! Map) return const {};

  final references = <String, Map<String, dynamic>>{};
  for (final entry in rawReferences.entries) {
    final key = entry.key;
    final value = entry.value;
    if (key is String && value is Map) {
      references[key] = Map<String, dynamic>.from(value);
    }
  }
  return references;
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
