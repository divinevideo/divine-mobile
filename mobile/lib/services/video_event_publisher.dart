// ABOUTME: Coordinates publishing an uploaded video to Nostr: builds and signs
// ABOUTME: the NIP-71 event, broadcasts it, and records the confirmed publish

import 'dart:async';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:creator_sync/creator_sync.dart';
import 'package:db_client/db_client.dart' hide Filter;
import 'package:meta/meta.dart';
import 'package:models/models.dart'
    hide NIP71VideoKinds, PendingUpload, UploadStatus;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/services/audio_extraction_service.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/event_api_client.dart';
import 'package:openvine/services/ios_device_attestation_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/published_event_local_echo.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/sound_silence_trimmer.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_publish/proofmode_publish_tagger.dart';
import 'package:openvine/services/video_publish/publish_timeline.dart';
import 'package:openvine/services/video_publish/retry_event_reuse.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/video_audio_publisher.dart';
import 'package:openvine/services/video_publish/video_event_tags.dart';
import 'package:openvine/services/video_publish/video_imeta_builder.dart';
import 'package:openvine/utils/async_utils.dart';
import 'package:openvine/utils/inspired_by_tags.dart';
import 'package:openvine/utils/newest_video_revision.dart';
import 'package:openvine/utils/nostr_replacement_timestamp.dart';
import 'package:openvine/utils/sound_reuse_source.dart';
import 'package:poll_repository/poll_repository.dart' show Poll;
import 'package:profile_repository/profile_repository.dart';
import 'package:rsvp_repository/rsvp_repository.dart'
    show CalendarEvent, RsvpException, RsvpRepository, RsvpRestrictedException;
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart' show VideosRepository;

export 'package:openvine/services/video_publish/signed_event_relay_publisher.dart'
    show outerPublishTimeoutFor;
export 'package:openvine/services/video_publish/video_audio_publisher.dart'
    show AudioReuseConsentChecker;

/// Publishes processed videos to Nostr relays.
///
/// The coordinator of a direct upload's publish: it assembles the NIP-71
/// event from the focused builders under `video_publish/`, signs it through
/// [AuthService], hands the signed event to [SignedEventRelayPublisher], and
/// records the confirmed publish locally. Retry-safe by construction — a
/// signed event is cached against its upload so "Try Again" re-broadcasts
/// the same id instead of minting a duplicate.
class VideoEventPublisher {
  VideoEventPublisher({
    required UploadManager uploadManager,
    required NostrClient nostrService,
    AuthService? authService,
    PersonalEventCacheService? personalEventCache,
    VideoEventService? videoEventService,
    BlossomUploadService? blossomUploadService,
    ProfileRepository? profileRepository,
    AudioExtractionService? audioExtractionService,
    ProfileStatsDao? profileStatsDao,
    SavedSoundsService? savedSoundsService,
    SoundSyncRepository? Function()? soundSyncRepositoryGetter,
    EventApiClient? eventApiClient,
    String trustedRelayUrl = AppConstants.defaultRelayUrl,
    AudioReuseConsentChecker? audioReuseConsentChecker,
    IosDeviceAttestationService? iosDeviceAttestationService,
    PublishedEventLocalEcho? publishedEventLocalEcho,
    ProofModePublishTagger? proofModeTagger,
    SoundSilenceTrimmer? soundSilenceTrimmer,
    VideosRepository Function()? videosRepositoryGetter,
    RsvpRepository Function()? rsvpRepositoryGetter,
    this.appVersion = '',
  }) : assert(
         proofModeTagger == null || iosDeviceAttestationService == null,
         'An injected proofModeTagger ignores iosDeviceAttestationService; '
         'give the attestation service to the tagger instead.',
       ),
       _uploadManager = uploadManager,
       _authService = authService,
       _personalEventCache = personalEventCache,
       _videoEventService = videoEventService,
       _profileStatsDao = profileStatsDao,
       _publishedEventLocalEcho = publishedEventLocalEcho,
       _videosRepositoryGetter = videosRepositoryGetter,
       _rsvpRepositoryGetter = rsvpRepositoryGetter,
       _relayPublisher = SignedEventRelayPublisher(
         nostrClient: nostrService,
         eventApiClient: eventApiClient,
         trustedRelayUrl: trustedRelayUrl,
       ),
       _proofModeTagger =
           proofModeTagger ??
           ProofModePublishTagger(
             iosDeviceAttestation:
                 iosDeviceAttestationService ?? IosDeviceAttestationService(),
             currentPubkeyHex: () => authService?.currentPublicKeyHex,
           ) {
    _audioPublisher = VideoAudioPublisher(
      nostrClient: nostrService,
      relayPublisher: _relayPublisher,
      authService: authService,
      blossomUploadService: blossomUploadService,
      profileRepository: profileRepository,
      audioExtractionService: audioExtractionService,
      savedSoundsService: savedSoundsService,
      soundSyncRepositoryGetter: soundSyncRepositoryGetter,
      audioReuseConsentChecker: audioReuseConsentChecker,
      soundSilenceTrimmer: soundSilenceTrimmer,
    );
  }

  static const String _logName = 'VideoEventPublisher';

  final UploadManager _uploadManager;
  final AuthService? _authService;
  final PersonalEventCacheService? _personalEventCache;
  final VideoEventService? _videoEventService;
  final ProfileStatsDao? _profileStatsDao;

  /// Makes the published event readable before any relay can serve it back.
  /// Null disables the write (tests, callers with no storage wired).
  final PublishedEventLocalEcho? _publishedEventLocalEcho;

  /// The videos repository a republish reads its newest revision from.
  final VideosRepository Function()? _videosRepositoryGetter;

  /// The repository an RSVP sticker's calendar event is published through;
  /// without, a video drops its RSVP sticker.
  final RsvpRepository Function()? _rsvpRepositoryGetter;

  /// Written into a new video's `version` tag; see [addAppVersionTag].
  final String appVersion;
  final SignedEventRelayPublisher _relayPublisher;
  late final VideoAudioPublisher _audioPublisher;
  final ProofModePublishTagger _proofModeTagger;

  static const VideoImetaBuilder _imetaBuilder = VideoImetaBuilder();

  // Statistics
  int _totalEventsPublished = 0;
  int _totalEventsFailed = 0;
  DateTime? _lastPublishTime;

  /// In-flight direct publishes keyed by the video's NIP-71 coordinate.
  /// Coalesces concurrent [publishDirectUpload] calls for the same post so
  /// only one addressable event is signed and broadcast (#6018).
  final Map<
    ({String author, int kind, String identifier}),
    Future<({bool success, Event? event})>
  >
  _inFlightDirectPublishes = {};

  /// The outer timeout that will bound the next WebSocket publish; see
  /// [SignedEventRelayPublisher.currentOuterPublishTimeout].
  Duration get currentOuterPublishTimeout =>
      _relayPublisher.currentOuterPublishTimeout;

  /// Configured authoritative relay used to classify account restrictions.
  @visibleForTesting
  String get trustedRelayUrlForTesting => _relayPublisher.trustedRelayUrl;

  /// Get publishing statistics
  Map<String, dynamic> get publishingStats => {
    'total_published': _totalEventsPublished,
    'total_failed': _totalEventsFailed,
    'last_publish_time': _lastPublishTime?.toIso8601String(),
  };

  /// Initialize the publisher
  Future<void> initialize() async {
    Log.debug(
      'Initializing VideoEventPublisher',
      name: _logName,
      category: LogCategory.video,
    );

    Log.info(
      'VideoEventPublisher initialized',
      name: _logName,
      category: LogCategory.video,
    );
  }

  /// Publishes an already-signed video [event] for [upload]; see
  /// [SignedEventRelayPublisher.publish] for the strategy.
  ///
  /// Throws:
  ///
  /// * [AccountRestrictedPublishException] when the authoritative REST
  ///   endpoint or configured Divine relay reports that the account is
  ///   suspended or banned.
  /// * [AsyncCancelledException] when [dispose] runs before the retry ladder
  ///   finishes.
  @visibleForTesting
  Future<bool> publishSignedVideoEvent({
    required PendingUpload upload,
    required Event event,
    bool isRetry = false,
  }) async {
    final outcome = await _relayPublisher.publish(event, isRetry: isRetry);
    return outcome == EventPublishOutcome.published;
  }

  /// Publish a video event with custom metadata
  ///
  /// [creditedSounds] are the audio tracks the edit mixes into the video. The
  /// credit names them when there are any, and [selectedAudio] otherwise: the
  /// render mixes the selected sound in only when the timeline has no track.
  ///
  /// Throws [AudioReuseNotPermittedException] when [selectedAudio] is not
  /// cleared for reuse — see [publishDirectUpload].
  /// Throws [AccountRestrictedPublishException] when an authoritative Divine
  /// publish surface reports that the account is suspended or banned.
  /// Throws [AsyncCancelledException] when [dispose] runs while the publish
  /// waits to retry — see [publishDirectUpload].
  /// Throws [VideoPublishIdentityException] for a full-length identity mismatch.
  Future<bool> publishVideoEvent({
    required PendingUpload upload,
    required bool allowVideoReuse,
    int videoKind = NIP71VideoKinds.addressableShortVideo,
    String? title,
    String? description,
    List<String>? hashtags,
    int? expirationTimestamp,
    bool allowAudioReuse = false,
    Duration? thumbnailTimestamp,
    List<String> collaboratorPubkeys = const [],
    List<String> mentionedPubkeys = const [],
    List<String> linkUrls = const [],
    List<VideoStickerRegion> stickerRegions = const [],
    Poll? poll,
    CalendarEvent? calendarEvent,
    String? inspiredByAddressableId,
    String? inspiredByRelayUrl,
    List<String> inspiredByNpubs = const [],
    List<ClipSourceCredit> clipSourceCredits = const [],
    String? seriesCoordinate,
    AudioEvent? selectedAudio,
    List<AudioEvent> creditedSounds = const [],
    AudioShareAttribution? audioShareAttribution,
    String? selectedAudioEventId,
    String? selectedAudioRelay,
    String? language,
    String? contentWarning,
    VideoReplyContext? replyContext,
    bool addReplyToFeed = false,
    List<String> textTrackRefs = const [],
    String textTrackLang = 'en',
    void Function()? onEventSigned,
    void Function()? onAudioReuseDegraded,
    DateTime? scheduledAt,
    void Function(Event event)? onScheduledEventSigned,
    void Function(Event event)? onPrivateEventSigned,
    void Function(Event event)? onPublishedEvent,
  }) async {
    // Create a temporary upload with updated metadata
    final updatedUpload = upload.copyWith(
      title: title ?? upload.title,
      description: description ?? upload.description,
      hashtags: hashtags ?? upload.hashtags,
    );

    return publishDirectUpload(
      updatedUpload,
      videoKind: videoKind,
      expirationTimestamp: expirationTimestamp,
      allowAudioReuse: allowAudioReuse,
      allowVideoReuse: allowVideoReuse,
      collaboratorPubkeys: collaboratorPubkeys,
      mentionedPubkeys: mentionedPubkeys,
      linkUrls: linkUrls,
      stickerRegions: stickerRegions,
      poll: poll,
      calendarEvent: calendarEvent,
      inspiredByAddressableId: inspiredByAddressableId,
      inspiredByRelayUrl: inspiredByRelayUrl,
      inspiredByNpubs: inspiredByNpubs,
      clipSourceCredits: clipSourceCredits,
      seriesCoordinate: seriesCoordinate,
      selectedAudio: selectedAudio,
      creditedSounds: creditedSounds,
      audioShareAttribution: audioShareAttribution,
      selectedAudioEventId: selectedAudioEventId,
      selectedAudioRelay: selectedAudioRelay,
      language: language,
      contentWarning: contentWarning,
      thumbnailTimestamp: thumbnailTimestamp,
      replyContext: replyContext,
      addReplyToFeed: addReplyToFeed,
      textTrackRefs: textTrackRefs,
      textTrackLang: textTrackLang,
      onEventSigned: onEventSigned,
      onAudioReuseDegraded: onAudioReuseDegraded,
      scheduledAt: scheduledAt,
      onScheduledEventSigned: onScheduledEventSigned,
      onPrivateEventSigned: onPrivateEventSigned,
      onPublishedEvent: onPublishedEvent,
    );
  }

  /// Publish a video directly without polling (for direct upload)
  ///
  /// Concurrent calls for the same NIP-71 coordinate (author, `videoKind`
  /// and the [PendingUpload.videoId] d-tag) are coalesced: the second caller
  /// awaits the in-flight publish's result instead of signing and broadcasting
  /// a duplicate event with a fresh id (#6018). The audio-reuse step can
  /// keep a publish in flight for 20s+, which is the window where the
  /// duplicates were minted.
  ///
  /// Returns `false` when the event or its poll could not be signed or
  /// broadcast, and when `selectedAudio`'s reuse consent could not be
  /// verified — the source-video lookup cannot tell a refusal from an
  /// unreachable server, so it is treated as a transport failure a retry can
  /// clear.
  ///
  /// With [scheduledAt] the event is signed with `created_at` and
  /// `published_at` set to that time, handed to [onScheduledEventSigned], and
  /// **not** broadcast: the caller hands it to the relay's hold queue
  /// (#3538). Nothing about it is persisted here either — a future-dated
  /// event must never enter the publish-retry channel, which would broadcast
  /// it as "now". [expirationTimestamp] is then expected to be relative to
  /// [scheduledAt] already. A [poll] or [calendarEvent] the video points to
  /// is the exception: it is broadcast at once, ahead of the held video, so
  /// an RSVP's title and start are public before the video is.
  ///
  /// With [onPrivateEventSigned] the event is handed to it and nothing at all
  /// is broadcast or kept for a retry: the video is for its creator alone. A
  /// catalog sound then goes uncredited by its own event, which would be
  /// public and name the video.
  ///
  /// Throws:
  ///
  /// * [AudioReuseNotPermittedException] if `selectedAudio`'s own event
  ///   forbids reuse ([AudioEvent.hasExplicitReuseConsent] without
  ///   [AudioEvent.allowsReuse]). That evidence needs no relay, so it is a
  ///   refusal rather than a transport failure and is raised instead of
  ///   folded into `false`.
  /// * [AccountRestrictedPublishException] if an authoritative Divine publish
  ///   surface reports that the signed-in account is suspended or banned.
  /// * [AsyncCancelledException] if [dispose] runs while the publish waits to
  ///   retry. That is teardown rather than a failed publish, so it is not
  ///   counted as one.
  /// * [VideoPublishIdentityException] for a full-length identity mismatch.
  Future<bool> publishDirectUpload(
    PendingUpload upload, {
    required bool allowVideoReuse,
    int videoKind = NIP71VideoKinds.addressableShortVideo,
    int? expirationTimestamp,
    bool allowAudioReuse = false,
    List<String> collaboratorPubkeys = const [],
    List<String> mentionedPubkeys = const [],
    List<String> linkUrls = const [],
    List<VideoStickerRegion> stickerRegions = const [],
    Poll? poll,
    CalendarEvent? calendarEvent,
    Duration? thumbnailTimestamp,
    String? inspiredByAddressableId,
    String? inspiredByRelayUrl,
    List<String> inspiredByNpubs = const [],
    List<ClipSourceCredit> clipSourceCredits = const [],
    String? seriesCoordinate,
    AudioEvent? selectedAudio,
    List<AudioEvent> creditedSounds = const [],
    AudioShareAttribution? audioShareAttribution,
    String? selectedAudioEventId,
    String? selectedAudioRelay,
    String? language,
    String? contentWarning,
    VideoReplyContext? replyContext,
    bool addReplyToFeed = false,
    List<String> textTrackRefs = const [],
    String textTrackLang = 'en',
    void Function()? onEventSigned,
    void Function()? onAudioReuseDegraded,
    DateTime? scheduledAt,
    void Function(Event event)? onScheduledEventSigned,
    void Function(Event event)? onPrivateEventSigned,
    void Function(Event event)? onPublishedEvent,
  }) async {
    final isNormalVideo = videoKind == NIP71VideoKinds.addressableNormalVideo;
    if (!isNormalVideo && videoKind != NIP71VideoKinds.addressableShortVideo) {
      throw ArgumentError.value(videoKind, 'videoKind');
    }
    if (isNormalVideo) _requireActiveUploadOwner(upload);

    final videoId = upload.videoId;
    if (videoId == null || upload.cdnUrl == null) {
      Log.error(
        'Cannot publish upload - missing videoId or cdnUrl',
        name: _logName,
        category: LogCategory.video,
      );
      return false;
    }

    final coordinate = (
      author: upload.nostrPubkey,
      kind: videoKind,
      identifier: videoId,
    );
    final inFlight = _inFlightDirectPublishes[coordinate];
    if (inFlight != null) {
      Log.warning(
        'Publish already in flight for video $videoId - awaiting its '
        'result instead of signing a duplicate event',
        name: _logName,
        category: LogCategory.video,
      );
      final outcome = await inFlight;
      if (outcome.event != null) onPublishedEvent?.call(outcome.event!);
      return outcome.success;
    }

    Event? publishedEvent;
    final publish = _publishDirectUploadUnlocked(
      upload,
      videoKind: videoKind,
      expirationTimestamp: expirationTimestamp,
      allowAudioReuse: allowAudioReuse,
      allowVideoReuse: allowVideoReuse,
      collaboratorPubkeys: collaboratorPubkeys,
      mentionedPubkeys: mentionedPubkeys,
      linkUrls: linkUrls,
      stickerRegions: stickerRegions,
      poll: poll,
      calendarEvent: calendarEvent,
      thumbnailTimestamp: thumbnailTimestamp,
      inspiredByAddressableId: inspiredByAddressableId,
      inspiredByRelayUrl: inspiredByRelayUrl,
      inspiredByNpubs: inspiredByNpubs,
      clipSourceCredits: clipSourceCredits,
      seriesCoordinate: seriesCoordinate,
      selectedAudio: selectedAudio,
      creditedSounds: creditedSounds,
      audioShareAttribution: audioShareAttribution,
      selectedAudioEventId: selectedAudioEventId,
      selectedAudioRelay: selectedAudioRelay,
      language: language,
      contentWarning: contentWarning,
      replyContext: replyContext,
      addReplyToFeed: addReplyToFeed,
      textTrackRefs: textTrackRefs,
      textTrackLang: textTrackLang,
      onEventSigned: onEventSigned,
      onAudioReuseDegraded: onAudioReuseDegraded,
      scheduledAt: scheduledAt,
      onScheduledEventSigned: onScheduledEventSigned,
      onPrivateEventSigned: onPrivateEventSigned,
      onPublishedEvent: (event) => publishedEvent = event,
    ).then((success) => (success: success, event: publishedEvent));
    _inFlightDirectPublishes[coordinate] = publish;
    try {
      final outcome = await publish;
      if (outcome.event != null) onPublishedEvent?.call(outcome.event!);
      return outcome.success;
    } finally {
      final _ = _inFlightDirectPublishes.remove(coordinate);
    }
  }

  /// Signs and broadcasts the video event. Must only be called from
  /// [publishDirectUpload], which holds the [_inFlightDirectPublishes]
  /// coalescing lock (#6018); calling it directly bypasses that lock and
  /// can mint a duplicate event. Every parameter is required, so a value
  /// [publishDirectUpload] forgets to forward fails to compile instead of
  /// silently falling back to a default.
  Future<bool> _publishDirectUploadUnlocked(
    PendingUpload upload, {
    required int videoKind,
    required int? expirationTimestamp,
    required bool allowAudioReuse,
    required bool allowVideoReuse,
    required List<String> collaboratorPubkeys,
    required List<String> mentionedPubkeys,
    required List<String> linkUrls,
    required List<VideoStickerRegion> stickerRegions,
    required Poll? poll,
    required CalendarEvent? calendarEvent,
    required Duration? thumbnailTimestamp,
    required String? inspiredByAddressableId,
    required String? inspiredByRelayUrl,
    required List<String> inspiredByNpubs,
    required List<ClipSourceCredit> clipSourceCredits,
    required String? seriesCoordinate,
    required AudioEvent? selectedAudio,
    required List<AudioEvent> creditedSounds,
    required AudioShareAttribution? audioShareAttribution,
    required String? selectedAudioEventId,
    required String? selectedAudioRelay,
    required String? language,
    required String? contentWarning,
    required VideoReplyContext? replyContext,
    required bool addReplyToFeed,
    required List<String> textTrackRefs,
    required String textTrackLang,
    required void Function()? onEventSigned,
    required void Function()? onAudioReuseDegraded,
    required DateTime? scheduledAt,
    required void Function(Event event)? onScheduledEventSigned,
    required void Function(Event event)? onPrivateEventSigned,
    required void Function(Event event)? onPublishedEvent,
  }) async {
    // Validate that at least one video URL is publishable. This prevents
    // local file paths and known dead media hosts from being published.
    if (!VideoImetaBuilder.hasPublishableVideoUrl(upload)) {
      Log.error(
        '❌ Cannot publish - no valid HTTP video URLs found. '
        'cdnUrl=${upload.cdnUrl}, fallbackUrl=${upload.fallbackUrl}, '
        'streamingMp4Url=${upload.streamingMp4Url}, '
        'streamingHlsUrl=${upload.streamingHlsUrl}',
        name: _logName,
        category: LogCategory.video,
      );
      return false;
    }

    final isNormalVideo = videoKind == NIP71VideoKinds.addressableNormalVideo;
    try {
      Log.debug(
        'Publishing direct upload: ${upload.videoId}',
        name: _logName,
        category: LogCategory.video,
      );

      // Generate unique identifier for the addressable event
      // Use videoId if available, otherwise generate from timestamp and upload ID
      final dTag =
          upload.videoId ??
          '${DateTime.now().millisecondsSinceEpoch}_${upload.id}';
      final tags = <List<String>>[
        ['d', dTag],
      ];

      // A scheduled post never reuses a cached event: its id is bound to the
      // chosen time, and the cached one would be a different post.
      final cachedId = upload.nostrEventId;
      final isPrivate = onPrivateEventSigned != null;
      final cached = scheduledAt == null && !isPrivate && cachedId != null
          ? _personalEventCache?.getEventById(cachedId)
          : null;
      final replacedEvent = signedVideoOf(upload, cached, kind: videoKind);

      if (replyContext != null) {
        addVideoReplyTags(tags, replyContext, addReplyToFeed: addReplyToFeed);
      }
      // Closed-caption refs, so a video edited with CC overlay captions
      // carries them from the first publish on.
      addTextTrackTags(tags, refs: textTrackRefs, lang: textTrackLang);

      final imetaTag = await _imetaBuilder.build(
        upload,
        thumbnailTimestamp: thumbnailTimestamp,
      );
      if (imetaTag == null) return false;
      tags.add(imetaTag);

      // Each sound whose licence asks for credit is credited in the content
      // and the summary: other clients rarely follow the `e … audio`
      // reference, and a sound added only in the editor has none. Credits
      // follow the render, which mixes the selected sound in only when the
      // timeline has no track.
      final creditLines = soundCreditLines(
        creditedSounds.isNotEmpty ? creditedSounds : [?selectedAudio],
      );

      addVideoMetadataTags(
        tags,
        upload: upload,
        creditLines: creditLines,
        publishedAt: scheduledAt ?? DateTime.now(),
        language: language,
        contentWarning: contentWarning,
        expirationTimestamp: expirationTimestamp,
      );
      addVideoCreditTags(
        tags,
        selfPubkeyHex: _authService?.currentPublicKeyHex,
        isReply: replyContext != null,
        collaboratorPubkeys: collaboratorPubkeys,
        mentionedPubkeys: mentionedPubkeys,
        inspiredByAddressableId: inspiredByAddressableId,
        inspiredByRelayUrl: inspiredByRelayUrl,
        inspiredByNpubs: inspiredByNpubs,
        clipSourceCredits: clipSourceCredits,
      );
      addVideoLinkTags(tags, linkUrls);
      addVideoSeriesTag(tags, seriesCoordinate);
      addStandaloneVideoStickerTags(tags, stickerRegions);
      addAppVersionTag(tags, appVersion);
      // A saved draft or queued job can bypass the editor's computed choices.
      // Enforce every mixed sound's restriction before publishing either the
      // video's permission tag or a reusable audio event.
      final soundForbidsDerivatives = [?selectedAudio, ...creditedSounds].any(
        (sound) => sound.externalSource?.license.allowsDerivatives == false,
      );
      final offersAudioReuse = allowAudioReuse && !soundForbidsDerivatives;
      final offersVideoReuse = allowVideoReuse && !soundForbidsDerivatives;
      // Written as true or false, so an edit keeps an explicit decline.
      tags.add(['allow_video_reuse', offersVideoReuse.toString()]);

      // The NIP-27 Inspired By person reference goes last, where readers
      // expect it.
      final content = withInspiredByContentReference(
        withSoundCreditLines(
          upload.description ?? upload.title ?? '',
          creditLines,
        ),
        inspiredByNpubs,
      );

      final soundCreditChanged = _audioPublisher.isSoundCreditChanged(
        signedVideo: replacedEvent,
        attribution: audioShareAttribution,
      );
      final reusedEvent = scheduledAt == null && !isPrivate
          ? await reusableRetryEvent(
              upload: upload,
              cached: cached,
              videoKind: videoKind,
              tags: tags,
              content: content,
              allowAudioReuse: offersAudioReuse,
              soundCreditChanged: soundCreditChanged,
            )
          : null;

      // Editor-only provider tracks have no pre-existing Nostr event id, so
      // they cannot be selected by the draft's Nostr-attribution fallback.
      // Give their provenance to the same primary credit bridge used by the
      // recorder, while preserving an explicit selected sound's precedence.
      final audioForCredit =
          selectedAudio ??
          creditedSounds
              .where((sound) => sound.isExternalProviderSound)
              .firstOrNull;
      final publishesSoundEvent =
          audioForCredit?.isExternalProviderSound ?? false;
      final audio = await _audioPublisher.resolveForPublish(
        upload: upload,
        videoDTag: dTag,
        allowAudioReuse: offersAudioReuse && !isPrivate,
        videoIsSigned: reusedEvent != null,
        keepSoundOf: soundCreditChanged ? null : replacedEvent,
        selectedAudio: isPrivate && publishesSoundEvent ? null : audioForCredit,
        audioShareAttribution: audioShareAttribution,
        selectedAudioEventId: selectedAudioEventId,
        selectedAudioRelay: selectedAudioRelay,
      );
      final bool audioReuseDegraded;
      switch (audio) {
        case VideoAudioBlocked():
          return false;
        case VideoAudioResolved(tags: final audioTags, :final reuseDegraded):
          audioReuseDegraded = reuseDegraded;
          tags.addAll(audioTags);
      }

      var proofTags = ProofModeTagResult.none;
      final storedProof = upload.hasProofMode ? upload.nativeProof : null;
      if (storedProof != null) {
        proofTags = await _proofModeTagger.addTags(
          tags,
          proof: storedProof,
          localVideoPath: upload.localVideoPath,
        );
      }

      if (isNormalVideo) _requireActiveUploadOwner(upload);
      final authService = _authService;
      if (authService == null) {
        Log.error(
          'Auth service is null - cannot create video event',
          name: _logName,
          category: LogCategory.video,
        );
        return false;
      }

      if (!authService.isAuthenticated) {
        Log.error(
          'User not authenticated - cannot create video event',
          name: _logName,
          category: LogCategory.video,
        );
        return false;
      }

      Log.debug(
        '📱 Creating and signing video event...',
        name: _logName,
        category: LogCategory.video,
      );
      Log.verbose(
        'Content: "$content"',
        name: _logName,
        category: LogCategory.video,
      );
      Log.verbose(
        'Tags: ${tags.length} tags',
        name: _logName,
        category: LogCategory.video,
      );

      // A retry that sends the video signed before carries the poll and the
      // calendar event it was signed with, which went out ahead of it;
      // another poll would be an orphan. Otherwise they go out last before
      // the video, so a step that stops the publish earlier leaves none
      // behind.
      if (reusedEvent == null) {
        addVideoStickerTags(
          tags,
          await _publishPollOf(
            stickerRegions,
            poll,
            upload: upload,
            authService: authService,
          ),
        );
        addVideoStickerTags(
          tags,
          await _publishCalendarEventOf(stickerRegions, calendarEvent),
        );
      }

      final signWatch = Stopwatch()..start();
      final scheduledCreatedAt = scheduledAt == null
          ? null
          : scheduledAt.millisecondsSinceEpoch ~/ 1000;
      // Authorization and creator identity may change during media or proof
      // preparation. A recap stays bound to its rendered cut's owner.
      if (isNormalVideo) _requireActiveUploadOwner(upload);
      final Event? event;
      if (reusedEvent != null) {
        event = reusedEvent;
      } else {
        final attestedPubkeyHex = proofTags.attestedPubkeyHex;
        final proof = proofTags.proof;
        if (attestedPubkeyHex != null &&
            proof != null &&
            authService.currentPublicKeyHex != attestedPubkeyHex) {
          _proofModeTagger.clearDeviceAttestationTags(tags, proof: proof);
        }

        final replacementCreatedAt = replacedEvent == null
            ? null
            : nextReplacementCreatedAtAfter(replacedEvent.createdAt);
        event = await authService.createAndSignEvent(
          kind: videoKind,
          content: content,
          tags: tags,
          createdAt: scheduledCreatedAt ?? replacementCreatedAt,
        );
      }
      signWatch.stop();
      logPublishPhase(
        PublishPhases.nostrSign,
        signWatch.elapsed,
        detail: reusedEvent != null
            ? PublishPhases.reusedDetail
            : PublishPhases.signedDetail,
      );

      if (event == null) {
        Log.error(
          'Failed to create and sign video event - createAndSignEvent returned null',
          name: _logName,
          category: LogCategory.video,
        );
        return false;
      }

      if (isNormalVideo &&
          (event.kind != videoKind ||
              event.pubkey != upload.nostrPubkey ||
              event.dTagValue != dTag)) {
        throw const VideoPublishIdentityException.signedCoordinateMismatch();
      }

      // Signing is a remote Keycast round-trip (~0.3-1.4s measured), so the
      // caller gets a step here rather than waiting out the whole phase. Kept
      // below the null check so a failed signing cannot advance the bar.
      onEventSigned?.call();

      if (onPrivateEventSigned != null) {
        onPrivateEventSigned(event);
        return true;
      }

      if (scheduledCreatedAt != null) {
        // A remote signer that re-stamps `created_at` returns a
        // self-consistent event the relay would either refuse as "not far
        // enough in the future" or, worse, publish now.
        if (event.createdAt != scheduledCreatedAt) {
          Log.error(
            'Signer changed created_at of scheduled event ${event.id} from '
            '$scheduledCreatedAt to ${event.createdAt}; refusing to schedule',
            name: _logName,
            category: LogCategory.video,
          );
          throw ScheduledSignatureTimestampException(
            requestedCreatedAt: scheduledCreatedAt,
            signedCreatedAt: event.createdAt,
          );
        }
        // The sound markers cannot heal on a later retry the way they do
        // for an immediate publish: this event is final once handed off.
        if (audioReuseDegraded) onAudioReuseDegraded?.call();
        Log.info(
          'Signed scheduled video event ${event.id} for $scheduledCreatedAt',
          name: _logName,
          category: LogCategory.video,
        );
        onScheduledEventSigned?.call(event);
        return true;
      }

      // A degraded event lacks the sound reference the creator asked for.
      // Caching it would make "Try Again" send it as it is, permanently
      // stranding the video without its sound. Skipping the write costs a
      // re-sign on retry and lets the tags heal.
      if (upload.nostrEventId != event.id && !audioReuseDegraded) {
        await _persistRetryableSignedEvent(upload, event);
      }

      Log.info(
        'Created video event: ${event.id}',
        name: _logName,
        category: LogCategory.video,
      );

      // Publish to Nostr relays with retry logic
      Log.info(
        '🚀 Starting relay publication for event ${event.id}',
        name: _logName,
        category: LogCategory.video,
      );

      if (isNormalVideo) _requireActiveUploadOwner(upload);
      final publishWatch = Stopwatch()..start();
      final publishResult = await publishSignedVideoEvent(
        upload: upload,
        event: event,
        isRetry: reusedEvent != null,
      );
      if (publishResult && audioReuseDegraded) {
        onAudioReuseDegraded?.call();
      }
      publishWatch.stop();
      logPublishPhase(PublishPhases.nostrPublish, publishWatch.elapsed);

      if (!publishResult) {
        Log.error(
          'Failed to publish to Nostr relays',
          name: _logName,
          category: LogCategory.video,
        );
        return false;
      }

      await _recordConfirmedPublish(
        upload,
        event,
        addToDiscoveryCache:
            !isNormalVideo && (replyContext == null || addReplyToFeed),
      );
      onPublishedEvent?.call(event);
      return true;
    } on AudioReuseNotPermittedException {
      // Not a publish failure the user can retry their way out of: the sound's
      // creator withheld reuse. Escape the generic catch below so the publish
      // layer can classify it and name the sound as the blocker.
      _totalEventsFailed++;
      rethrow;
    } on AccountRestrictedPublishException {
      _totalEventsFailed++;
      rethrow;
    } on RsvpRestrictedException {
      // A protected-minor verdict that came in during the upload: the publish
      // layer names the sticker instead of calling it a network failure.
      _totalEventsFailed++;
      rethrow;
    } on VideoPublishIdentityException {
      rethrow;
    } on ScheduledSignatureTimestampException {
      // The signer answered with a different publish time; the caller turns
      // that into a scheduling failure rather than a transport one.
      _totalEventsFailed++;
      rethrow;
    } on AsyncCancelledException {
      // Disposed mid-retry: teardown rather than a failed publish, so it is
      // neither counted nor logged as one. The caller decides what it means.
      rethrow;
    } catch (e, stackTrace) {
      Log.error(
        'Error publishing direct upload: $e',
        name: _logName,
        category: LogCategory.video,
      );
      Log.verbose(
        '📱 Stack trace: $stackTrace',
        name: _logName,
        category: LogCategory.video,
      );
      _totalEventsFailed++;
      return false;
    }
  }

  /// Broadcasts a held scheduled [event] from this device (#3538).
  ///
  /// Always a retry-mode publish: the relay may have published the event
  /// already, and the retry ladder's presence check turns that into a
  /// confirmed publish instead of a second broadcast.
  ///
  /// The relay may also have published an earlier copy of the post under
  /// another id: a re-dated copy differs only in its time fields
  /// (`created_at`, `published_at`, `expiration`). Any event at the post's
  /// address therefore counts as published here, unlike the
  /// upload ladder, where an older revision can lack what the new one
  /// carries (#9306). A failed address read only means the broadcast goes
  /// ahead.
  Future<EventPublishOutcome> broadcastScheduledEvent(Event event) =>
      _relayPublisher.publishScheduled(event);

  /// Runs the confirmed-publish side effects for a scheduled [event] the
  /// relay (or this app, in its stead) has just published (#3538).
  ///
  /// [uploadId] names the `PendingUpload` whose media the event references;
  /// it may be gone by now, in which case only the upload status update is
  /// skipped.
  Future<void> recordScheduledPublish(Event event, {String? uploadId}) {
    final upload = uploadId == null ? null : _uploadManager.getUpload(uploadId);
    return _recordConfirmedPublish(upload, event, addToDiscoveryCache: true);
  }

  /// Makes a relay-confirmed [event] visible locally: local echo, the
  /// discovery cache, the upload's published status, and the profile stats
  /// invalidation that bumps the creator's video count.
  /// Posts a video whose signed event was kept private until now, and returns
  /// whether a relay took it.
  ///
  /// It is signed again with the current time, because the feeds order posts
  /// by it and the video is new to everyone else.
  Future<bool> publishPrivateEvent(Event kept) async {
    final now =
        DateTime.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerSecond;
    final event = await _authService?.createAndSignEvent(
      kind: kept.kind,
      content: kept.content,
      tags: [
        for (final tag in kept.tags)
          if (tag.firstOrNull == 'published_at')
            ['published_at', '$now']
          else
            tag,
      ],
      createdAt: now,
    );
    if (event == null || event.pubkey != kept.pubkey) return false;
    final outcome = await _relayPublisher.publish(event);
    if (outcome != EventPublishOutcome.published) return false;
    await _recordConfirmedPublish(null, event, addToDiscoveryCache: true);
    return true;
  }

  Future<void> _recordConfirmedPublish(
    PendingUpload? upload,
    Event event, {
    required bool addToDiscoveryCache,
  }) async {
    await _publishedEventLocalEcho?.record(event);

    final videoEventService = _videoEventService;
    if (videoEventService != null && addToDiscoveryCache) {
      try {
        videoEventService.addVideoEvent(VideoEvent.fromNostrEvent(event));
        Log.info(
          'Added confirmed video to discovery cache: ${event.id}',
          name: _logName,
          category: LogCategory.video,
        );
      } catch (e) {
        Log.warning(
          'Failed to add confirmed video to discovery cache: $e',
          name: _logName,
          category: LogCategory.video,
        );
      }
    }

    if (upload != null) {
      await _uploadManager.updateUploadStatus(
        upload.id,
        UploadStatus.published,
        nostrEventId: event.id,
      );
    }

    _totalEventsPublished++;
    _lastPublishTime = DateTime.now();

    // Invalidate the author's profile stats so the video count updates at
    // once. The event names its author; the client's key cache can still be
    // '' here (#8321).
    if (event.pubkey.isNotEmpty) {
      unawaited(_profileStatsDao?.deleteStats(event.pubkey));
      Log.debug(
        'Invalidated profile stats cache for new video',
        name: _logName,
        category: LogCategory.video,
      );
    }

    Log.info(
      'Successfully published direct upload: ${event.id}',
      name: _logName,
      category: LogCategory.video,
    );
    Log.debug(
      'Video URL: ${upload?.cdnUrl}',
      name: _logName,
      category: LogCategory.video,
    );
  }

  /// The poll, quiz or slider sticker among [regions], pointing at [poll]
  /// once that is published for [upload], signed through [authService]; none
  /// when there is no such sticker.
  ///
  /// The poll goes out before the video that points to it, so a viewer never
  /// finds the video without its poll. A poll sticker whose poll is missing,
  /// or of another kind, is left out: there would be nothing to vote on. A
  /// video carries one; any further poll sticker is left out too.
  ///
  /// A scheduled post's poll goes out now, ahead of the post.
  ///
  /// Throws a [PollPublishException] if the poll could not be signed or no
  /// relay took it, and lets an [AccountRestrictedPublishException] through.
  Future<List<VideoStickerRegion>> _publishPollOf(
    List<VideoStickerRegion> regions,
    Poll? poll, {
    required PendingUpload upload,
    required AuthService authService,
  }) async {
    final pollRegion = regions
        .where((region) => region.kind.isPoll)
        .firstOrNull;
    if (pollRegion == null) return const [];
    if (poll == null || videoStickerKindOf(poll.kind) != pollRegion.kind) {
      Log.warning(
        'Dropping a ${pollRegion.kind.name} sticker with no poll to publish',
        name: _logName,
        category: LogCategory.video,
      );
      return const [];
    }
    final pollId = await _publishPoll(
      poll,
      upload: upload,
      authService: authService,
    );
    return [pollRegion.withTarget(pollId)];
  }

  /// The RSVP sticker among [regions], pointing at [calendarEvent] once that
  /// is published; none when there is no such sticker.
  ///
  /// The calendar event goes out before the video that points to it, so a
  /// viewer never finds the video without its event. Published again with
  /// the same id, as when the video is edited, it replaces the one before and
  /// keeps the RSVPs on it. An RSVP sticker without its calendar event is
  /// left out: there would be nothing to answer. A video carries one; any
  /// further RSVP sticker is left out too.
  ///
  /// Throws an [RsvpException] if the calendar event could not be published,
  /// an [RsvpRestrictedException] when the account may not plan one.
  Future<List<VideoStickerRegion>> _publishCalendarEventOf(
    List<VideoStickerRegion> regions,
    CalendarEvent? calendarEvent,
  ) async {
    final rsvpRegion = regions
        .where((region) => region.kind == VideoStickerKind.rsvp)
        .firstOrNull;
    if (rsvpRegion == null) return const [];
    final repository = _rsvpRepositoryGetter?.call();
    if (calendarEvent == null || repository == null) {
      Log.warning(
        'Dropping an RSVP sticker with no calendar event to publish',
        name: _logName,
        category: LogCategory.video,
      );
      return const [];
    }
    final address = await repository.publishCalendarEvent(calendarEvent);
    Log.info(
      'Published calendar event $address',
      name: _logName,
      category: LogCategory.video,
    );
    return [rsvpRegion.withTarget(address)];
  }

  /// Signs [poll] through [authService] and publishes it, its votes expected
  /// on the trusted relay; the id of its event.
  ///
  /// The poll is stamped with when [upload] began, so an attempt that has to
  /// sign it again, because the post was edited or the video signed with it was
  /// not kept, signs the same event, and the relays keep one poll. An upload
  /// that starts over, or a change to client attribution, signs another.
  ///
  /// Throws a [PollPublishException] if it could not be signed or no relay
  /// took it, and lets an [AccountRestrictedPublishException] through.
  Future<String> _publishPoll(
    Poll poll, {
    required PendingUpload upload,
    required AuthService authService,
  }) async {
    final event = await authService.createAndSignEvent(
      kind: Poll.eventKind,
      content: poll.question,
      tags: poll.toTags(relayUrl: _relayPublisher.trustedRelayUrl),
      createdAt:
          upload.createdAt.millisecondsSinceEpoch ~/
          Duration.millisecondsPerSecond,
    );
    if (event == null) {
      throw const PollPublishException('Could not sign the poll of a video');
    }
    final outcome = await _relayPublisher.publishViaWebSocket(event);
    if (outcome != EventPublishOutcome.published) {
      throw PollPublishException(
        'No relay took poll ${event.id}; not publishing its video',
      );
    }
    Log.info(
      'Published poll ${event.id}',
      name: _logName,
      category: LogCategory.video,
    );
    return event.id;
  }

  void _requireActiveUploadOwner(PendingUpload upload) {
    final auth = _authService;
    if (auth == null ||
        !auth.isAuthenticated ||
        auth.currentPublicKeyHex != upload.nostrPubkey) {
      throw const VideoPublishIdentityException.inactiveOwner();
    }
  }

  Future<void> _persistRetryableSignedEvent(
    PendingUpload upload,
    Event event,
  ) async {
    _personalEventCache?.cacheUserEvent(event);
    await _uploadManager.updateUploadStatus(
      upload.id,
      upload.status,
      nostrEventId: event.id,
    );
  }

  /// Publishes the owner's original sound without uploading another video.
  Future<String?> publishOriginalSound({
    required String videoPath,
    required String videoDTag,
    required String videoTitle,
    required String ownerPubkey,
    int videoKind = 34236,
    bool Function()? isOperationCurrent,
  }) => _audioPublisher.publishOriginalSound(
    videoPath: videoPath,
    videoDTag: videoDTag,
    videoTitle: videoTitle,
    ownerPubkey: ownerPubkey,
    videoKind: videoKind,
    isOperationCurrent: isOperationCurrent,
  );

  /// Replaces only audio-sharing tags on a signed, addressable owner video,
  /// rebuilt from the revision Divine's REST API returns, or the newest a
  /// relay returns when the API has none as new as the opened one and the
  /// opened one's Nostr timestamp is known (#11250). The signed opened copy
  /// in the personal event cache is used instead when the read returns an
  /// older revision, or none and did not complete.
  ///
  /// Throws [SoundReusePublicationException] if no revision can be built
  /// from (the read finds the video gone, or falls short and no signed copy
  /// of the opened revision is held), or signing or publication fails.
  Future<VideoEvent> republishWithAudioReuse({
    required VideoEvent existingEvent,
    required String audioEventId,
    required String audioRelayHint,
    bool Function()? isOperationCurrent,
  }) async {
    final auth = _authService;
    final owner = existingEvent.pubkey;
    final kind = existingEvent.eventKind;
    if (isOperationCurrent?.call() == false ||
        auth == null ||
        auth.currentPublicKeyHex != owner ||
        !NostrHexUtils.isValidEventId(audioEventId) ||
        (kind != 34236 && kind != 34235)) {
      throw const SoundReusePublicationException(
        'Invalid sound-sharing account or event',
      );
    }
    final latest = await newestVideoRevision(
      _videosRepositoryGetter?.call().fetchLatestVideoRevision,
      existingEvent,
      logName: _logName,
      cachedEvent: _personalEventCache?.getEventById,
    );
    if (latest == null) {
      throw const SoundReusePublicationException(
        'Newest revision of the source video unavailable',
      );
    }
    final current = VideoEvent.fromNostrEvent(latest, permissive: true);
    if (!soundReuseSourceUnchanged(existingEvent, current, audioEventId) ||
        auth.currentPublicKeyHex != owner ||
        isOperationCurrent?.call() == false) {
      throw const SoundReusePublicationException(
        'Source video or account changed during sound approval',
      );
    }
    final originalTags = Nip89ClientTag.withoutClientTag(latest.tags);
    final dTags = originalTags
        .where((t) => t.isNotEmpty && t[0] == 'd')
        .toList();
    if (dTags.length != 1 ||
        dTags.single.length != 2 ||
        dTags.single[1].isEmpty) {
      throw const SoundReusePublicationException(
        'Invalid source video coordinate',
      );
    }
    final tags =
        originalTags
            .where(
              (t) =>
                  t.isEmpty ||
                  (t[0] != 'allow_audio_reuse' &&
                      !(t[0] == 'e' && t.length >= 4 && t[3] == 'audio')),
            )
            .map(List<String>.from)
            .toList()
          ..add(['allow_audio_reuse', 'true'])
          ..add(['e', audioEventId, audioRelayHint, 'audio']);
    final event = await auth.createAndSignEvent(
      kind: latest.kind,
      content: latest.content,
      tags: tags,
      createdAt: nextReplacementCreatedAtAfter(latest.createdAt),
    );
    if (isOperationCurrent?.call() == false ||
        event == null ||
        event.pubkey != owner ||
        auth.currentPublicKeyHex != owner) {
      throw const SoundReusePublicationException(
        'Sound-sharing signature unavailable or account changed',
      );
    }
    if (await _relayPublisher.publishViaWebSocket(event) !=
        EventPublishOutcome.published) {
      throw const SoundReusePublicationException(
        'Sound-sharing replacement rejected by relays',
      );
    }
    final updated = VideoEvent.fromNostrEvent(event, permissive: true);
    if (auth.currentPublicKeyHex == owner) {
      _personalEventCache?.cacheUserEvent(event);
      _videoEventService?.updateVideoEvent(updated);
    }
    return updated;
  }

  /// Republish a video event with added text-track tags for subtitles.
  ///
  /// Rebuilds from the revision Divine's REST API returns, or the newest a
  /// relay returns when the API has none as new as [existingEvent] and its
  /// Nostr timestamp is known, not from [existingEvent] itself (#11250). The
  /// signed copy of [existingEvent] in the personal event cache, or
  /// [readBeforeUpload], is used instead when the read returns an older
  /// revision, or none and did not complete. Its
  /// caption tracks in [textTrackLang], and any that name no
  /// language, are replaced by one tag per ref ([textTrackRef] followed by
  /// each entry in [extraTextTrackRefs]) for read-time redundancy; tracks in
  /// other languages and other kinds of track stay, unless they point at one
  /// of those refs. Returns the updated
  /// video event after relay acceptance, or `null` if [existingEvent] is not
  /// the signed-in account's, no revision can be built from (the read finds
  /// the video gone, or falls short with no signed copy in hand), or
  /// publishing failed.
  ///
  /// Pass [readBeforeUpload] when [existingEvent] is the floor of a revision
  /// the caller already read and signed off on, such as one read before an
  /// upload: when the read here falls short, the republish builds on it
  /// instead of failing because this device never cached it.
  ///
  /// Throws [AccountRestrictedPublishException] when the configured Divine
  /// relay reports that the account is suspended or banned.
  Future<VideoEvent?> republishWithSubtitles({
    required VideoEvent existingEvent,
    required String textTrackRef,
    List<String> extraTextTrackRefs = const [],
    String textTrackLang = 'en',
    Event? readBeforeUpload,
  }) async {
    bool ownsVideo() =>
        _authService?.currentPublicKeyHex == existingEvent.pubkey;
    if (!ownsVideo()) {
      Log.error(
        'Cannot republish subtitles for video ${existingEvent.id}: '
        "it is not the signed-in account's",
        name: _logName,
        category: LogCategory.video,
      );
    }
    final latest = ownsVideo()
        ? await newestVideoRevision(
            _videosRepositoryGetter?.call().fetchLatestVideoRevision,
            existingEvent,
            logName: _logName,
            cachedEvent: (id) => id == readBeforeUpload?.id
                ? readBeforeUpload
                : _personalEventCache?.getEventById(id),
          )
        : null;
    final editedRefs = [textTrackRef, ...extraTextTrackRefs];
    final tags = [
      for (final tag in Nip89ClientTag.withoutClientTag(latest?.tags ?? []))
        if (tag.isNotEmpty &&
            !_isReplacedTrack(tag, lang: textTrackLang, editedRefs: editedRefs))
          List<String>.from(tag),
    ];

    // The reason a revision is missing was logged where it was looked up.
    if (latest == null ||
        !ownsVideo() ||
        !tags.any((tag) => tag.length >= 2 && tag.first == 'd')) {
      if (latest != null) {
        final reason = ownsVideo()
            ? 'missing d tag'
            : 'the signed-in account changed while its newest revision was '
                  'read';
        Log.error(
          'Cannot republish subtitles for video ${existingEvent.id}: $reason',
          name: _logName,
          category: LogCategory.video,
        );
      }
      return null;
    }

    // Readers use the first text-track as the primary track. Keep the
    // edited captions ahead of retained translations and chapter tracks.
    final updatedTags = <List<String>>[];
    addTextTrackTags(updatedTags, refs: editedRefs, lang: textTrackLang);
    updatedTags.addAll(tags);

    // Sign the updated event
    final event = await _authService?.createAndSignEvent(
      kind: latest.kind,
      content: latest.content,
      tags: updatedTags,
      createdAt: nextReplacementCreatedAtAfter(latest.createdAt),
    );

    if (event == null || event.pubkey != existingEvent.pubkey || !ownsVideo()) {
      Log.error(
        'Failed to sign republished event with subtitles',
        name: _logName,
        category: LogCategory.video,
      );
      return null;
    }

    // Publish to relays before updating local cache. A WebSocket send is not
    // enough here; rejected subtitle republishes must not appear locally.
    final published =
        await _relayPublisher.publishViaWebSocket(event) ==
        EventPublishOutcome.published;
    if (!published) return null;

    final updatedVideo = VideoEvent.fromNostrEvent(event, permissive: true);
    if (!ownsVideo()) return updatedVideo;

    try {
      _personalEventCache?.cacheUserEvent(event);
      _videoEventService?.updateVideoEvent(updatedVideo);
    } catch (e) {
      Log.warning(
        'Failed to update local cache after subtitle republish: $e',
        name: _logName,
        category: LogCategory.video,
      );
    }

    return updatedVideo;
  }

  /// Whether [tag] is a caption track in [lang] or without a language, or
  /// any `text-track` at one of [editedRefs]. One 39307 address serves every
  /// language, so a kept track there would play this edit.
  static bool _isReplacedTrack(
    List<String> tag, {
    required String lang,
    required List<String> editedRefs,
  }) {
    final trackLang = tag.length > 4 ? tag[4].trim().toLowerCase() : '';
    return tag.first == 'text-track' &&
        ((tag.length > 1 && editedRefs.contains(tag[1])) ||
            (isCaptionTextTrackType(tag.length > 3 ? tag[3] : null) &&
                (trackLang.isEmpty || trackLang == lang.trim().toLowerCase())));
  }

  /// Publishes a Kind 39307 subtitle event for [video] and returns its
  /// addressable ref `39307:<pubkey>:subtitles:<vineId>`, or `null` on
  /// failure (not authenticated, no addressable id, sign/publish failed).
  ///
  /// The event takes [video]'s own Nostr timestamp. If concurrent saves read
  /// the same prior video revision, their timestamps can tie. NIP-01 resolves
  /// the tie independently for the video and subtitle events.
  ///
  /// Throws [AccountRestrictedPublishException] when the configured Divine
  /// relay reports that the account is suspended or banned.
  Future<String?> publishSubtitleEvent({
    required VideoEvent video,
    required String vttContent,
    required String blossomUrl,
    String lang = 'en',
  }) async {
    final vineId = video.vineId;
    if (vineId == null ||
        vineId.isEmpty ||
        _authService?.currentPublicKeyHex != video.pubkey) {
      return null;
    }
    return publishSubtitleTrack(
      vineId: vineId,
      videoKind: video.referenceKind,
      vttContent: vttContent,
      blossomUrl: blossomUrl,
      lang: lang,
      createdAt: video.nostrCreatedAt,
    );
  }

  /// Publishes a Kind 39307 subtitle event for the video with [vineId] and
  /// returns its addressable ref `39307:<pubkey>:subtitles:<vineId>`, or
  /// `null` on failure.
  ///
  /// Unlike [publishSubtitleEvent] this needs no published [VideoEvent], so
  /// the initial publish can attach captions before the video event exists —
  /// addressable `a` refs make the forward reference safe. [createdAt]
  /// defaults to the signer's current time.
  ///
  /// Throws [AccountRestrictedPublishException] when the configured Divine
  /// relay reports that the account is suspended or banned.
  Future<String?> publishSubtitleTrack({
    required String vineId,
    required String vttContent,
    required String blossomUrl,
    String lang = 'en',
    int? videoKind,
    int? createdAt,
  }) async {
    final pubkey = _authService?.currentPublicKeyHex;
    if (pubkey == null || vineId.isEmpty) return null;

    final dTag = _subtitleEventDTag(vineId);
    final parentKind =
        videoKind ?? NIP71VideoKinds.getPreferredAddressableKind();

    final event = await _authService?.createAndSignEvent(
      kind: NIP71VideoKinds.subtitleEventKind,
      content: vttContent,
      tags: [
        ['d', dTag],
        ['a', '$parentKind:$pubkey:$vineId'],
        ['url', blossomUrl],
        ['m', 'text/vtt'],
        ['l', lang],
      ],
      createdAt: createdAt,
    );
    if (event == null ||
        event.pubkey != pubkey ||
        _authService?.currentPublicKeyHex != pubkey) {
      Log.error(
        'Failed to sign subtitle event',
        name: _logName,
        category: LogCategory.video,
      );
      return null;
    }

    final ok =
        await _relayPublisher.publishViaWebSocket(event) ==
        EventPublishOutcome.published;
    if (!ok) {
      Log.warning(
        'Failed to publish subtitle event',
        name: _logName,
        category: LogCategory.video,
      );
      return null;
    }
    return subtitleEventAddress(pubkey: pubkey, vineId: vineId);
  }

  /// The address of the Kind 39307 subtitle event [pubkey] publishes for the
  /// video with [vineId], `39307:<pubkey>:subtitles:<vineId>`. One address
  /// serves every language, so a video can name it before it is replaced.
  static String subtitleEventAddress({
    required String pubkey,
    required String vineId,
  }) =>
      '${NIP71VideoKinds.subtitleEventKind}:$pubkey:${_subtitleEventDTag(vineId)}';

  static String _subtitleEventDTag(String vineId) => 'subtitles:$vineId';

  void dispose() {
    Log.debug(
      'Disposing VideoEventPublisher',
      name: _logName,
      category: LogCategory.video,
    );
    _relayPublisher.dispose();
  }
}
