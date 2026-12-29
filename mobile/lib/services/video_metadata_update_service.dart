// ABOUTME: Service that orchestrates the video-metadata-edit republish flow.
// ABOUTME: Extracts all business logic from the presentation layer into the service layer.

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:collection/collection.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:models/models.dart'
    show
        ClipSourceCredit,
        VideoEvent,
        clipSourceCreditTagMarker,
        withSoundCreditLines;
import 'package:nostr_client/nostr_client.dart' show Nip89ClientTag;
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip92/imeta_tag.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/video_editor/clip_flash_check.dart';
import 'package:openvine/models/video_editor/metadata_size_limit.dart';
import 'package:openvine/models/video_editor/published_video_editor_seed.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_metadata_update_error.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/utils/collaborator_tags.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/inspired_by_tags.dart';
import 'package:openvine/utils/newest_video_revision.dart';
import 'package:openvine/utils/nostr_replacement_timestamp.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';
import 'package:post_live_activity_repository/post_live_activity_repository.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart'
    show LatestVideoRevision, VideoRevisionFloor;

/// Result returned by [VideoMetadataUpdateService.updateVideo].
sealed class VideoUpdateResult {
  const VideoUpdateResult();
}

/// The re-publish succeeded.
class VideoUpdateSuccess extends VideoUpdateResult {
  const VideoUpdateSuccess({
    required this.updatedEvent,
    required this.inviteFailureCount,
  });

  final VideoEvent updatedEvent;

  /// Number of collaborator invites that failed to send (may be 0).
  final int inviteFailureCount;
}

/// The re-publish failed with an unrecoverable error.
class VideoUpdateFailure extends VideoUpdateResult {
  const VideoUpdateFailure(this.reason);

  /// Why it failed. The exception itself is logged by the service and never
  /// travels to the UI — see `.claude/rules/error_handling.md`.
  final VideoMetadataUpdateError reason;
}

/// Carries a [VideoMetadataUpdateError] out of the deep call chain to the one
/// handler at the end of `updateVideo`. Private: nothing outside this file
/// needs to catch it, and the code is what escapes.
class _VideoUpdateException implements Exception {
  const _VideoUpdateException(this.reason, this.message);

  final VideoMetadataUpdateError reason;
  final String message;

  @override
  String toString() => 'VideoUpdateException(${reason.name}): $message';
}

/// No revision of the video could be built from, so nothing was published.
/// See `newestVideoRevision` for when.
class VideoUpdateOriginalUnavailable extends VideoUpdateResult {
  const VideoUpdateOriginalUnavailable();
}

/// Tag names the metadata-edit flow always rebuilds from the editor state
/// or re-derives from the original event's parsed fields.
const _editRebuiltTagNames = {
  'd',
  'imeta',
  'title',
  'summary',
  't',
  'published_at',
  'duration',
  'alt',
  'allow_audio_reuse',
  'allow_video_reuse',
};

/// Whether [tag] is rebuilt by the edit flow instead of copied verbatim.
///
/// Every other tag on the original event — audio-attribution `e` tags,
/// engagement counts, expiration, relay hints, ProofMode/C2PA
/// provenance, reply threading, subtitle text-tracks, … — is preserved
/// unchanged so a metadata edit does not drop data it does not own. The tags
/// come from the newest revision on the relays, so a tag another device added
/// after the editor opened survives too.
///
/// [isVideoReply] gates the inspired-by a-tag: the edit flow only rebuilds
/// that tag for non-reply videos (see the rebuild block in `updateVideo`),
/// so on a reply the inspired-by a-tag must be preserved rather than stripped
/// — otherwise it would be dropped with no replacement.
bool _isEditRebuiltTag(List<String> tag, {required bool isVideoReply}) {
  if (tag.isEmpty) return false;
  final name = tag.first;
  if (_editRebuiltTagNames.contains(name)) return true;
  // NIP-36 / NIP-32 content-warning group.
  if (name == 'content-warning') return true;
  if (name == 'L' && tag.length >= 2 && tag[1] == 'content-warning') {
    return true;
  }
  if (name == 'l' && tag.length >= 3 && tag[2] == 'content-warning') {
    return true;
  }
  // Collaborator p-tags; mention/reply p-tags are preserved.
  if (name == 'p' &&
      tag.length >= 4 &&
      tag[3].toLowerCase() == 'collaborator') {
    return true;
  }
  // Inspired-by p-tags mirror the inspired-by a-tag's lifecycle: owned by
  // the edit flow on non-reply videos (stripped here, re-emitted from the
  // editor state) so clearing or changing attribution updates the tag. On a
  // reply, emission is suppressed too, so preserve verbatim — otherwise the
  // tag would be dropped with no replacement.
  if (!isVideoReply &&
      name == 'p' &&
      tag.length >= 4 &&
      tag[3].toLowerCase() == inspiredByPTagMarker) {
    return true;
  }
  // Inspired-by a-tags (publish writes a 'mention' marker, edit writes
  // 'inspired-by' unless it keeps the same video). Only owned on non-reply
  // videos; on a reply these are reply-threading metadata (or a genuine
  // inspired-by the edit flow cannot represent) and are preserved verbatim.
  // Unmarked reply-root a-tags are preserved either way. Match the marker case-insensitively to mirror the
  // parser and the collaborator check above.
  if (!isVideoReply &&
      name == 'a' &&
      tag.length >= 4 &&
      (tag[3].toLowerCase() == 'mention' ||
          tag[3].toLowerCase() == 'inspired-by') &&
      tag[1].startsWith('${NIP71VideoKinds.addressableShortVideo}:')) {
    return true;
  }
  // clip-source tags are factual provenance for reused footage. The metadata
  // edit flow preserves them, then re-derives missing clip-source p-tags from
  // the preserved a-tags so clearing manual attribution does not erase creator
  // notification targets.
  return false;
}

List<ClipSourceCredit> _clipSourceCreditsFromPreservedTags(
  Iterable<List<String>> tags,
) {
  final credits = <ClipSourceCredit>[];
  final seen = <String>{};

  for (final tag in tags) {
    if (tag.length < 4 ||
        tag[0] != 'a' ||
        tag[3].toLowerCase() != clipSourceCreditTagMarker ||
        !tag[1].startsWith('${NIP71VideoKinds.addressableShortVideo}:')) {
      continue;
    }

    final credit = ClipSourceCredit.fromAddressableId(
      addressableId: tag[1],
      relayUrl: tag[2].isEmpty ? null : tag[2],
    );
    if (seen.add(credit.identityKey)) credits.add(credit);
  }

  return credits;
}

/// Sends collaborator invites to any pubkeys added since the last publish.
///
/// Returns a map of pubkey → [CollaboratorInviteResult] for each *new*
/// collaborator. Collaborators already present in [previousCollaboratorPubkeys]
/// are skipped.
Future<Map<String, CollaboratorInviteResult>>
sendPostPublishCollaboratorInvites({
  required CollaboratorInviteService inviteService,
  required VideoEvent video,
  required Iterable<String> previousCollaboratorPubkeys,
  required Iterable<String> updatedCollaboratorPubkeys,
  String relayHint = collaboratorInviteRelayHint,
}) async {
  final previous = canonicalCollaboratorPubkeys(
    identifiers: previousCollaboratorPubkeys,
    creatorIdentifier: video.pubkey,
  );
  final updated = canonicalCollaboratorPubkeys(
    identifiers: updatedCollaboratorPubkeys,
    creatorIdentifier: video.pubkey,
  );
  final newCollaborators = updated
      .where((pubkey) => !previous.contains(pubkey))
      .toSet();
  if (newCollaborators.isEmpty) return const {};

  final videoAddress = video.addressableId;
  if (videoAddress == null) {
    return {
      for (final pubkey in newCollaborators)
        pubkey: const CollaboratorInviteResult(
          success: false,
          error: 'Published video has no address for a collaborator invite',
        ),
    };
  }
  final results = <String, CollaboratorInviteResult>{};
  for (final pubkey in newCollaborators) {
    try {
      results[pubkey] = await inviteService.sendInvite(
        collaboratorPubkey: pubkey,
        creatorPubkey: video.pubkey,
        videoAddress: videoAddress,
        title: video.title,
        thumbnailUrl: video.thumbnailUrl,
        relayHint: relayHint,
      );
    } on Object catch (e, stackTrace) {
      Log.warning(
        'Failed to send post-publish collaborator invite: $e\n$stackTrace',
        name: 'VideoMetadataUpdateService',
        category: LogCategory.video,
      );
      results[pubkey] = CollaboratorInviteResult(
        success: false,
        error: e.toString(),
      );
    }
  }
  return results;
}

/// Orchestrates the video-metadata-edit republish flow.
///
/// Responsibilities:
/// - Preserves the original event's imeta variants and updates the thumbnail.
/// - Optionally uploads a new thumbnail to Blossom.
/// - Assembles the replacement NIP-71 Nostr event.
/// - Signs the event and publishes it, succeeding only once a relay accepts it.
/// - Updates the in-process event caches.
/// - Sends post-publish collaborator invites.
///
/// All dependencies are constructor-injected for testability.
class VideoMetadataUpdateService {
  const VideoMetadataUpdateService({
    required AuthService authService,
    required BlossomUploadService blossomService,
    required SignedEventRelayPublisher relayPublisher,
    required PersonalEventCacheService personalEventCache,
    required VideoEventService videoEventService,
    required Future<LatestVideoRevision> Function(
      String addressableId, {
      VideoRevisionFloor? notOlderThan,
    })
    readLatestRevision,
    required CollaboratorInviteService collaboratorInviteService,
    Future<ClipFlashCheck?> Function(VideoEvent video)?
    checkPublishedVideoFlashes,
    MentionResolutionService? mentionResolutionService,
    PostLiveActivityRepository? liveActivity,
  }) : _authService = authService,
       _blossomService = blossomService,
       _relayPublisher = relayPublisher,
       _personalEventCache = personalEventCache,
       _videoEventService = videoEventService,
       _readLatestRevision = readLatestRevision,
       _collaboratorInviteService = collaboratorInviteService,
       _checkPublishedVideoFlashes = checkPublishedVideoFlashes,
       _mentionResolutionService = mentionResolutionService,
       _liveActivity = liveActivity;

  final AuthService _authService;
  final BlossomUploadService _blossomService;
  final SignedEventRelayPublisher _relayPublisher;
  final PersonalEventCacheService _personalEventCache;
  final VideoEventService _videoEventService;

  /// Reads the newest revision at a video address, as
  /// `VideosRepository.fetchLatestVideoRevision` does.
  final Future<LatestVideoRevision> Function(
    String addressableId, {
    VideoRevisionFloor? notOlderThan,
  })
  _readLatestRevision;
  final CollaboratorInviteService _collaboratorInviteService;
  final PostLiveActivityRepository? _liveActivity;

  /// Tells the post Live Activity the post has a new event, so its stats
  /// registration follows the edit. Best-effort: it never fails the edit.
  void _noteEdited(VideoEvent updated) {
    final liveActivity = _liveActivity;
    if (liveActivity == null) return;
    try {
      runDetached(
        liveActivity.noteEdited(
          postCoordinate:
              '${updated.shareKind}:${updated.pubkey}:${updated.stableId}',
          newEventId: updated.id,
        ),
        'note the post edit to its Live Activity',
        logName: 'VideoMetadataUpdateService',
        category: LogCategory.video,
      );
    } catch (error, stackTrace) {
      Log.warning(
        'Could not note the edit to the post Live Activity: $error',
        name: 'VideoMetadataUpdateService',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Measures a published video for rapid flashing before allowing an edit to
  /// remove an existing `flashing-lights` content warning.
  ///
  /// Returning `null` or throwing keeps the existing warning so offline or
  /// failed checks never strip a required photosensitivity label.
  final Future<ClipFlashCheck?> Function(VideoEvent video)?
  _checkPublishedVideoFlashes;

  /// Resolves `@` mentions in an edited description to the accounts they
  /// name. Without one, an edit adds no mention tags.
  final MentionResolutionService? _mentionResolutionService;

  /// Pubkeys of the accounts the edited description mentions.
  ///
  /// Resolves explicit picks and newly introduced typed names. A typed name
  /// already in the opened caption is left alone unless explicitly picked,
  /// so editing unrelated text cannot tag a different account with that name.
  /// A failed lookup publishes the edit without new mention tags.
  Future<List<String>> _resolveDescriptionMentions({
    required VideoEditorProviderState editorState,
    required String openedDescription,
  }) async {
    final resolver = _mentionResolutionService;
    final description = editorState.description;
    if (resolver == null) return const [];
    final descriptionChanged = description != openedDescription;
    final selectedMentions = [
      for (final mention in editorState.captionMentions)
        MentionBinding(
          display: mention.display,
          pubkey: mention.pubkey,
          start: mention.start,
          end: mention.end,
        ),
    ];
    if (selectedMentions.isEmpty &&
        (!descriptionChanged || !description.contains('@'))) {
      return const [];
    }

    try {
      final result = await resolver.resolveTextMentions(
        rawText: description,
        selectedMentions: selectedMentions,
        currentUserPubkey: _authService.currentPublicKeyHex,
        previousText: openedDescription,
      );
      return result.resolvedPubkeys;
    } on Object catch (e) {
      Log.warning(
        'Mention resolution failed during video update; '
        'continuing without new mention tags: $e',
        name: 'VideoMetadataUpdateService',
        category: LogCategory.video,
      );
      return const [];
    }
  }

  /// Re-publishes [originalVideo] with the metadata from [editorState].
  ///
  /// The replacement is built from the revision Divine's REST API returns,
  /// or the newest a relay returns when the API has none as new as
  /// [originalVideo] and its Nostr timestamp is known, not from
  /// [originalVideo], which is the one the editor opened: another device may
  /// have replaced it since. A field the editor left as it was seeded takes
  /// the newest revision's value. Pass
  /// [editorBaseline] when the screen has seen a newer revision since it
  /// seeded the form. When the read returns an older revision, or none and
  /// did not complete, the signed copy of the opened revision held in the
  /// personal event cache is used; after a thumbnail upload, the revision
  /// read before it is. Without one, or when the read finds the video gone,
  /// nothing is published and the result is [VideoUpdateOriginalUnavailable].
  ///
  /// If [newThumbnailFile] is non-null, it is uploaded to Blossom before
  /// the event is signed; on upload failure the original thumbnail URL is
  /// kept and the republish continues.
  ///
  /// [initialCollaboratorPubkeys] is used to determine which collaborators
  /// are new (and therefore need an invite DM).
  Future<VideoUpdateResult> updateVideo({
    required VideoEvent originalVideo,
    required VideoEditorProviderState editorState,
    required Set<String> initialCollaboratorPubkeys,
    VideoEvent? editorBaseline,
    File? newThumbnailFile,
  }) async {
    final owner = originalVideo.pubkey;
    bool ownsEdit() => _authService.currentPublicKeyHex == owner;
    try {
      if (!_authService.isAuthenticated || !ownsEdit()) {
        throw const _VideoUpdateException(
          VideoMetadataUpdateError.notAuthenticated,
          'User not authenticated',
        );
      }
      if (editorState.metadataLimitReached) {
        throw const _VideoUpdateException(
          VideoMetadataUpdateError.metadataLimitReached,
          'Metadata exceeds 64KB limit',
        );
      }

      final openedEditorState = editorStateFromPublishedVideo(
        editorBaseline ?? originalVideo,
      );
      // Resolve mentions before reading the latest signed revision, so a
      // concurrent metadata update during profile lookup is not overwritten.
      final mentionedPubkeys = await _resolveDescriptionMentions(
        editorState: editorState,
        openedDescription: openedEditorState.description,
      );
      if (!ownsEdit()) {
        return const VideoUpdateFailure(
          VideoMetadataUpdateError.notAuthenticated,
        );
      }

      var latest = await newestVideoRevision(
        _readLatestRevision,
        originalVideo,
        logName: 'VideoMetadataUpdateService',
        cachedEvent: _personalEventCache.getEventById,
      );
      if (latest == null) return const VideoUpdateOriginalUnavailable();
      if (!ownsEdit()) {
        return const VideoUpdateFailure(
          VideoMetadataUpdateError.notAuthenticated,
        );
      }

      String? uploadedThumbnailUrl;
      if (newThumbnailFile != null) {
        final beforeUpload = latest.id == originalVideo.id
            ? originalVideo
            : VideoEvent.fromNostrEvent(latest, permissive: true);
        _imetaTagsForEdit(latest.tags, fallback: beforeUpload);
        final uploadResult = await _blossomService.uploadImage(
          imageFile: newThumbnailFile,
          nostrPubkey: owner,
        );
        if (uploadResult.success && uploadResult.cdnUrl != null) {
          uploadedThumbnailUrl = uploadResult.cdnUrl;
        } else {
          Log.error(
            'Thumbnail upload failed during video update; keeping original',
            name: 'VideoMetadataUpdateService',
            category: LogCategory.video,
          );
        }

        // A subtitle or sound may have been published while Blossom was
        // uploading. Use the last revision we saw as the floor for this read,
        // and as the copy to build from when this read returns an older
        // revision, or none and did not complete.
        final seen = latest;
        latest = await newestVideoRevision(
          _readLatestRevision,
          beforeUpload.copyWith(eventCreatedAt: seen.createdAt),
          logName: 'VideoMetadataUpdateService',
          // The video passed is always the revision seen, so that is the
          // only copy this read can fall back to.
          cachedEvent: (_) => seen,
        );
        if (latest == null) return const VideoUpdateOriginalUnavailable();
      }

      final video = VideoEvent.fromNostrEvent(latest, permissive: true);
      // The seed keeps every valid signed tag, legacy ones above the publish
      // limit included, so the merge starts from all of them.
      final latestEditorState = editorStateFromPublishedVideo(video);
      final latestHashtags = latestEditorState.tags;
      // A REST row can omit signed tags even when its event ID matches.
      final edits = _rebaseEdits(
        editorState,
        opened: openedEditorState,
        latest: latestEditorState,
      );
      // A republish is Divine's own publish: the signer stamps attribution
      // from the current preference (#8176).
      final originalTags = Nip89ClientTag.withoutClientTag(latest.tags);

      // A pubkey promoted from a plain mention to a collaborator in this
      // edit changes role: drop its stale 'mention' p-tag so it is not
      // double-listed alongside the rebuilt 'collaborator' p-tag.
      final collaboratorPubkeys = canonicalCollaboratorPubkeys(
        identifiers: edits.collaboratorPubkeys,
        creatorIdentifier: _authService.currentPublicKeyHex,
      );
      if (collaboratorPubkeys.length > VideoEditorConstants.maxCollaborators) {
        final existingCollaborators = canonicalCollaboratorPubkeys(
          identifiers: video.collaboratorPubkeys,
          creatorIdentifier: _authService.currentPublicKeyHex,
        );
        if (collaboratorPubkeys.difference(existingCollaborators).isNotEmpty) {
          // Do not silently discard either device's collaborator choices.
          if (ownsEdit()) _showNewestRevision(latest, video);
          throw const _VideoUpdateException(
            VideoMetadataUpdateError.concurrentEditsOverLimit,
            'Concurrent edits exceed the collaborator limit',
          );
        }
      }
      final mergedHashtags = edits.tags
          .map(HashtagExtractor.normalizeVideoHashtag)
          .whereType<String>()
          .toSet();
      if (mergedHashtags.length > HashtagExtractor.maxHashtagsPerVideo &&
          mergedHashtags.difference(latestHashtags).isNotEmpty) {
        if (ownsEdit()) _showNewestRevision(latest, video);
        throw const _VideoUpdateException(
          VideoMetadataUpdateError.concurrentEditsOverLimit,
          'Concurrent edits exceed the hashtag limit',
        );
      }
      final title = edits.title.trim();
      final description = edits.description.trim();
      if (exceedsMetadataByteLimit(
        title: title,
        description: description,
        tags: mergedHashtags,
      )) {
        if (ownsEdit()) _showNewestRevision(latest, video);
        throw const _VideoUpdateException(
          VideoMetadataUpdateError.metadataLimitReached,
          'Merged metadata exceeds 64KB limit',
        );
      }
      bool isPromotedMentionPTag(List<String> tag) {
        if (tag.length < 4 ||
            tag.first != 'p' ||
            tag[3].toLowerCase() != 'mention') {
          return false;
        }
        return collaboratorPubkeys.contains(normalizeToHex(tag[1].trim()));
      }

      // Preserve every tag the edit flow does not own; the owned ones are
      // rebuilt from the editor state below.
      final isVideoReply = video.isVideoReply;
      final thumbnailUrl = uploadedThumbnailUrl;
      final preservedTags = [
        for (final tag in originalTags)
          if (!_isEditRebuiltTag(tag, isVideoReply: isVideoReply) &&
              !isPromotedMentionPTag(tag))
            if (thumbnailUrl != null && _isLegacyThumbnailTag(tag))
              [tag.first, thumbnailUrl, ...tag.skip(2)]
            else
              tag,
      ];

      final tags = <List<String>>[];

      // Required 'd' tag — must match the original to replace the event.
      tags.add(['d', latest.dTagValue]);

      final imetaTags = _imetaTagsForEdit(originalTags, fallback: video);
      tags.addAll(
        thumbnailUrl == null
            ? imetaTags
            : imetaTags.map((tag) => _replaceImetaThumbnail(tag, thumbnailUrl)),
      );

      // Always written, even empty: the relay rejects a video event with no
      // `title` tag, and first publish writes `["title", ""]` for untitled
      // videos.
      tags.add(['title', title]);

      // Other clients can publish a summary distinct from the caption.
      final signedSummaries = originalTags
          .where((tag) => tag.firstOrNull == 'summary')
          .toList();
      if (edits.description == latestEditorState.description &&
          signedSummaries.isNotEmpty) {
        tags.addAll(signedSummaries);
      } else if (description.isNotEmpty) {
        tags.add([
          'summary',
          withSoundCreditLines(
            description,
            video.soundCredits.map((credit) => credit.line),
          ),
        ]);
      }

      for (final hashtag in mergedHashtags) {
        tags.add(['t', hashtag]);
      }

      // Mirror the NIP-36 / NIP-32 tag group written at original publish. A
      // warning another app added stays even when the editor has no label for
      // it: dropping it on an unrelated edit is the unsafe direction.
      //
      // A published flashing-lights warning also stays unless a current flash
      // check confirms this video does not flash beyond WCAG 2.3.1 (#11891).
      final effectiveContentWarnings = Set<ContentLabel>.of(
        edits.contentWarnings,
      );
      if (edits.publishedFlashCheck?.flashes ?? false) {
        effectiveContentWarnings.add(ContentLabel.flashingLights);
      }
      if (latestEditorState.contentWarnings.contains(
            ContentLabel.flashingLights,
          ) &&
          !effectiveContentWarnings.contains(ContentLabel.flashingLights)) {
        final verifiedNoFlashing = await _canRemoveFlashingLightsWarning(
          latestVideo: video,
          editorState: editorState,
        );
        if (!ownsEdit()) {
          return const VideoUpdateFailure(
            VideoMetadataUpdateError.notAuthenticated,
          );
        }
        if (!verifiedNoFlashing) {
          effectiveContentWarnings.add(ContentLabel.flashingLights);
        }
      }

      final warnings = {
        for (final label in effectiveContentWarnings) label.value,
        ...video.contentWarningLabels.where(
          (label) =>
              label.trim().isNotEmpty && ContentLabel.fromValue(label) == null,
        ),
      };
      if (warnings.isNotEmpty) {
        tags
          ..add(['content-warning', warnings.first])
          ..add(['L', 'content-warning']);
        for (final warning in warnings) {
          tags.add(['l', warning, 'content-warning']);
        }
      }

      if (video.publishedAt != null) {
        tags.add(['published_at', video.publishedAt!]);
      }
      if (video.duration != null) {
        tags.add(['duration', video.duration.toString()]);
      }
      if (video.altText != null) {
        tags.add(['alt', video.altText!]);
      }

      tags.addAll(buildCollaboratorPTags(collaboratorPubkeys));

      // The parser exposes an unmarked lowercase reply-root a-tag through
      // inspiredByVideo too. Do not turn that parent reference into creator
      // attribution when republishing a video reply.
      if (edits.inspiredByVideo case final inspiredBy? when !isVideoReply) {
        // Publish marks the a-tag 'mention', and an Add yours answer counts
        // as joining its chain only while it does, so an edit that keeps the
        // same video keeps that marker.
        final keepsMention = originalTags.any(
          (tag) =>
              tag.length >= 4 &&
              tag[0] == 'a' &&
              tag[1] == inspiredBy.addressableId &&
              tag[3].toLowerCase() == 'mention',
        );
        tags.add([
          'a',
          inspiredBy.addressableId,
          inspiredBy.relayUrl ?? '',
          if (keepsMention) 'mention' else 'inspired-by',
        ]);
      }

      tags.add(['allow_audio_reuse', edits.allowAudioReuse.toString()]);
      tags.add([
        'allow_video_reuse',
        edits.offersVideoReuse.toString(),
      ]);

      tags.addAll(preservedTags);
      tags.addAll(
        buildClipSourceCreditPTags(
          existingTags: tags,
          clipSourceCredits: _clipSourceCreditsFromPreservedTags(preservedTags),
          selfPubkey: _authService.currentPublicKeyHex,
        ),
      );

      // The resolved accounts belong to this device's caption. A newer
      // caption that won the merge must not inherit those bindings.
      // Preserved tags win deduplication, and secondary inspired-by credits
      // whose only representation is their rebuilt p-tag must not be
      // displaced by a new mention tag.
      if (edits.description == editorState.description) {
        final pTagOnlyInspiredBy = _pTagOnlyInspiredByPubkeys(
          isVideoReply: isVideoReply,
          inspiredByNpubs: edits.inspiredByNpubs,
          inspiredByAddressableId: edits.inspiredByVideo?.addressableId,
        );
        tags.addAll(
          buildMentionPTags(
            mentionedPubkeys,
            excludedPubkeys: {
              ...collaboratorPubkeys,
              ...pTagOnlyInspiredBy,
              ?_authService.currentPublicKeyHex,
              for (final tag in tags)
                if (tag.length >= 2 && tag.first == 'p') tag[1],
            },
          ),
        );
      }

      // p-tag the inspired-by creator(s) so they are notifiable. Emitted
      // after [preservedTags] so preserved caption-mention p-tags win dedup
      // and @token resolution. Reply-gated like the a-tag above; on a reply
      // any legacy inspired-by p-tag is preserved verbatim instead. Unlike
      // the sibling a-tag (which keeps its shipped `relayUrl ?? ''` shape),
      // the p-tag deliberately falls back to the default relay so a usable
      // hint always accompanies the notify tag.
      if (!isVideoReply) {
        tags.addAll(
          buildInspiredByPTags(
            existingTags: tags,
            addressableId: edits.inspiredByVideo?.addressableId,
            npubs: edits.inspiredByNpubs,
            relayHint: edits.inspiredByVideo?.relayUrl,
            selfPubkey: _authService.currentPublicKeyHex,
          ),
        );
      }

      // An edit cannot change the sounds, so their credit lines stay as
      // published; the editor never showed them.
      final content = withInspiredByContentReference(
        withSoundCreditLines(
          description,
          video.soundCredits.map((credit) => credit.line),
        ),
        edits.inspiredByNpubs,
      );

      // Use raw Nostr created_at, not the stable NIP-71 published_at value
      // exposed through VideoEvent.createdAt, so relays accept replacements.
      if (!ownsEdit()) {
        return const VideoUpdateFailure(
          VideoMetadataUpdateError.notAuthenticated,
        );
      }
      final event = await _authService.createAndSignEvent(
        kind: latest.kind,
        content: content,
        tags: tags,
        createdAt: nextReplacementCreatedAtAfter(latest.createdAt),
      );

      if (event == null || event.pubkey != owner || !ownsEdit()) {
        throw const _VideoUpdateException(
          VideoMetadataUpdateError.couldNotSign,
          'Failed to create updated event',
        );
      }

      // Waits for a relay's NIP-01 `OK`: a socket write alone is not
      // acceptance, and a rejected edit must not be reported or cached as
      // published.
      final outcome = await _relayPublisher.publishViaWebSocket(event);
      if (outcome != EventPublishOutcome.published) {
        throw const _VideoUpdateException(
          VideoMetadataUpdateError.publishRejected,
          'No relay accepted the updated event',
        );
      }

      final updatedVideoEvent = VideoEvent.fromNostrEvent(
        event,
        permissive: true,
      );
      final previousCollaborators = {
        ...initialCollaboratorPubkeys,
        ...video.collaboratorPubkeys,
      };
      if (!ownsEdit()) {
        return VideoUpdateSuccess(
          updatedEvent: updatedVideoEvent,
          inviteFailureCount: collaboratorPubkeys
              .difference(
                canonicalCollaboratorPubkeys(
                  identifiers: previousCollaborators,
                  creatorIdentifier: owner,
                ),
              )
              .length,
        );
      }
      _personalEventCache.cacheUserEvent(event);
      _videoEventService.updateVideoEvent(updatedVideoEvent);

      final inviteFailureCount = await _sendCollaboratorInvites(
        video: updatedVideoEvent,
        // Collaborators the newest revision already credits were invited when
        // it was published.
        initialCollaboratorPubkeys: previousCollaborators,
        updatedCollaboratorPubkeys: collaboratorPubkeys,
      );

      _noteEdited(updatedVideoEvent);

      return VideoUpdateSuccess(
        updatedEvent: updatedVideoEvent,
        inviteFailureCount: inviteFailureCount,
      );
    } on Object catch (e) {
      Log.error(
        'Failed to update video: $e',
        name: 'VideoMetadataUpdateService',
        category: LogCategory.video,
      );
      return VideoUpdateFailure(
        e is _VideoUpdateException
            ? e.reason
            : VideoMetadataUpdateError.generic,
      );
    }
  }

  /// Keeps media variants separate so URLs, MIME types, and hashes stay
  /// associated with their own rendition. A legacy top-level video URL
  /// can provide the playable media when no imeta tag has one.
  static List<List<String>> _imetaTagsForEdit(
    List<List<String>> originalTags, {
    required VideoEvent fallback,
  }) {
    final imetaTags = <List<String>>[];
    var hasPlayableUrl = false;
    for (final tag in originalTags) {
      if (tag.isEmpty || tag.first != 'imeta') continue;
      final filtered = <String>['imeta'];
      var removedLocalUrl = false;
      parseImetaTag(tag, (key, value) {
        if (key == 'url') {
          if (!_isHttpUrl(value)) {
            removedLocalUrl = true;
            return;
          }
          hasPlayableUrl = true;
        }
        filtered.add('$key $value');
      });
      if (removedLocalUrl && filtered.length == 1) continue;
      imetaTags.add(removedLocalUrl ? filtered : tag);
    }
    if (hasPlayableUrl) return imetaTags;
    final url = fallback.videoUrl;
    if (!_isHttpUrl(url)) {
      throw const _VideoUpdateException(
        VideoMetadataUpdateError.noPlayableVideoUrl,
        'Cannot update video: no valid HTTP video URLs found',
      );
    }
    return [
      [
        'imeta',
        'url $url',
        'm video/mp4',
        if (fallback.thumbnailUrl case final thumbnail?) 'image $thumbnail',
        if (fallback.blurhash case final blurhash?) 'blurhash $blurhash',
        if (fallback.dimensions case final dimensions?) 'dim $dimensions',
        if (fallback.sha256 case final sha256?) 'x $sha256',
        if (fallback.fileSize case final fileSize?) 'size $fileSize',
      ],
      ...imetaTags,
    ];
  }

  static List<String> _replaceImetaThumbnail(
    List<String> tag,
    String thumbnailUrl,
  ) {
    final updated = ['imeta'];
    parseImetaTag(tag, (key, value) {
      if (key != 'image' && key != 'thumb') updated.add('$key $value');
    });
    return updated..add('image $thumbnailUrl');
  }

  /// Legacy clients can read the cover from these top-level tags.
  static bool _isLegacyThumbnailTag(List<String> tag) =>
      tag.length >= 2 &&
      (tag.first == 'thumb' ||
          tag.first == 'thumbnail' ||
          tag.first == 'image' ||
          (tag.first == 'r' && tag.length >= 3 && tag[2] == 'thumbnail'));

  static bool _isHttpUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    return url.startsWith('http://') || url.startsWith('https://');
  }

  /// Whether an edit may remove an existing `flashing-lights` warning from
  /// [latestVideo].
  ///
  /// Reuses [VideoEditorProviderState.publishedFlashCheck] when it was
  /// measured by the current detector for the same playable URL; otherwise runs
  /// [_checkPublishedVideoFlashes]. Any missing checker, error, or flashing
  /// result returns `false` so the warning stays.
  Future<bool> _canRemoveFlashingLightsWarning({
    required VideoEvent latestVideo,
    required VideoEditorProviderState editorState,
  }) async {
    final latestUrl = latestVideo.videoUrl;
    final existingCheck = editorState.publishedFlashCheck;
    if (existingCheck != null &&
        existingCheck.isCurrent &&
        latestUrl != null &&
        latestUrl.isNotEmpty &&
        editorState.publishedVideoUrl == latestUrl) {
      return !existingCheck.flashes;
    }

    final checker = _checkPublishedVideoFlashes;
    if (checker == null) return false;
    try {
      final result = await checker(latestVideo);
      return result != null && result.isCurrent && !result.flashes;
    } on Object catch (error, stackTrace) {
      Log.warning(
        '⚡ Flash check failed during video update; keeping flashing lights '
        'warning',
        name: 'VideoMetadataUpdateService',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }

  /// Inspired-by creator pubkeys whose only credit on the republished event
  /// is their rebuilt `inspired-by` `p` tag.
  ///
  /// The first non-empty entry in [inspiredByNpubs] is credited in the content
  /// attribution line, and [inspiredByAddressableId]'s creator is credited by
  /// the `a` tag. Any other person in [inspiredByNpubs] would disappear from
  /// attribution if a new caption-mention `p` tag displaced their
  /// `inspired-by` `p` tag.
  static Set<String> _pTagOnlyInspiredByPubkeys({
    required bool isVideoReply,
    required Iterable<String> inspiredByNpubs,
    required String? inspiredByAddressableId,
  }) {
    if (isVideoReply) return const {};
    final allNpubHexes = resolveInspiredByCreatorHexes(npubs: inspiredByNpubs);
    if (allNpubHexes.isEmpty) return const {};

    String? firstNonEmptyNpub;
    for (final npub in inspiredByNpubs) {
      final trimmed = npub.trim();
      if (trimmed.isNotEmpty) {
        firstNonEmptyNpub = trimmed;
        break;
      }
    }
    final contentCreditedHex = firstNonEmptyNpub == null
        ? null
        : resolveInspiredByCreatorHexes(
            npubs: [firstNonEmptyNpub],
          ).firstOrNull;
    final videoCreditedHex = inspiredByAddressableId == null
        ? null
        : resolveInspiredByCreatorHexes(
            addressableId: inspiredByAddressableId,
          ).firstOrNull;

    return {
      for (final hex in allNpubHexes)
        if (hex != contentCreditedHex && hex != videoCreditedHex) hex,
    };
  }

  /// Replaces the stale copies of a video whose edit was refused with
  /// [latest], so reopening it shows what the other device changed.
  void _showNewestRevision(Event latest, VideoEvent video) {
    _personalEventCache.cacheUserEvent(latest);
    _videoEventService.updateVideoEvent(video);
  }

  /// Sends DM invites to newly added collaborators and returns the failure
  /// count (0 means all invites succeeded or there were no new collaborators).
  Future<int> _sendCollaboratorInvites({
    required VideoEvent video,
    required Set<String> initialCollaboratorPubkeys,
    required Set<String> updatedCollaboratorPubkeys,
  }) async {
    final results = await sendPostPublishCollaboratorInvites(
      inviteService: _collaboratorInviteService,
      video: video,
      previousCollaboratorPubkeys: initialCollaboratorPubkeys,
      updatedCollaboratorPubkeys: updatedCollaboratorPubkeys,
    );
    return results.values
        .where((result) => !result.success && !result.retryablePending)
        .length;
  }
}

/// [edited], moved from the revision it was seeded from onto a newer one: a
/// field this edit left as [opened] seeded it takes [latest]'s value, so a
/// change another device made to a field this edit did not touch survives.
VideoEditorProviderState _rebaseEdits(
  VideoEditorProviderState edited, {
  required VideoEditorProviderState opened,
  required VideoEditorProviderState latest,
}) {
  T pick<T>(T Function(VideoEditorProviderState state) field) =>
      const DeepCollectionEquality().equals(field(edited), field(opened))
      ? field(latest)
      : field(edited);
  // Any metadata change makes the editor store the title and caption trimmed.
  // When another device changed the text, a value that differs from the seed
  // only by trimming was not edited here, so the newer text wins.
  String pickText(String Function(VideoEditorProviderState state) field) {
    final seeded = field(opened);
    final value = field(edited);
    if (value == seeded) return field(latest);
    if (field(latest) == seeded) return value;
    return value == seeded.trim() ? field(latest) : value;
  }

  Set<T> applySetEdits<T>(
    Set<T> Function(VideoEditorProviderState state) field,
  ) {
    final before = field(opened);
    final after = field(edited);
    return field(latest).difference(before.difference(after))
      ..addAll(after.difference(before));
  }

  final inspiredByVideo = pick((state) => state.inspiredByVideo);
  return edited.copyWith(
    title: pickText((state) => state.title),
    description: pickText((state) => state.description),
    tags: applySetEdits((state) => state.tags),
    contentWarnings: applySetEdits((state) => state.contentWarnings),
    collaboratorPubkeys: applySetEdits((state) => state.collaboratorPubkeys),
    inspiredByVideo: inspiredByVideo,
    clearInspiredByVideo: inspiredByVideo == null,
    inspiredByNpubs: pick((state) => state.inspiredByNpubs),
    allowAudioReuse: pick((state) => state.allowAudioReuse),
    allowVideoReuse: pick((state) => state.allowVideoReuse),
  );
}
