// ABOUTME: Video Event model for NIP-71 compliant video events
// OpenVine uses kind 34236 (addressable short videos)
// Parses video metadata from Nostr events with support for
// kinds 22, 21, 34236, 34235

import 'dart:convert';
import 'dart:math' as math;

import 'package:meta/meta.dart';
import 'package:models/src/caption_text_track.dart';
import 'package:models/src/content_warning_tag.dart';
import 'package:models/src/nip71_video_kinds.dart';
import 'package:models/src/nostr_hex_utils.dart';
import 'package:models/src/sound_credit.dart';
import 'package:models/src/video_attribution.dart';
import 'package:models/src/video_sticker_region.dart';
import 'package:models/src/video_url_resolver.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:text_sanitizer/text_sanitizer.dart';

/// The marker on the `r` tag of a web page a video links to, such as the
/// page of a link sticker: `["r", <url>, "link"]`. An unmarked `r` tag is
/// read as one of the video's own media URLs.
const String videoLinkTagMarker = 'link';

/// The marker on the `a` tag that names the series a video is an episode of:
/// `["a", "30005:<creator pubkey>:<series d-tag>", "", "series"]`. Other `a`
/// tags on a video credit or reply to something else.
const String videoSeriesTagMarker = 'series';

String? _usableThumbnailUrl(Object? value) {
  final url = value?.toString();
  if (url == null || url.isEmpty) return null;
  if (!VideoUrlResolver.isValidVideoUrl(url)) return null;
  if (VideoUrlResolver.isKnownDeadMediaUrl(url)) return null;
  return url;
}

/// A creator's reuse marker (`allow_audio_reuse`, `allow_video_reuse`) on a
/// video event.
///
/// Read liberally: surrounding whitespace and letter case are ignored, so
/// `FALSE` declines like `false`. A value that is neither `true` nor `false`
/// is [invalid], and every reader treats it as no consent.
enum ReuseConsent {
  granted,
  declined,
  unspecified,
  invalid;

  /// Classifies a marker's value; `null` or blank is [unspecified].
  static ReuseConsent fromMarker(String? value) {
    final normalized = value?.trim().toLowerCase();
    return switch (normalized) {
      'true' => granted,
      'false' => declined,
      null || '' => unspecified,
      _ => invalid,
    };
  }
}

/// The creator's `allow_audio_reuse` marker on a video event.
typedef AudioReuseConsent = ReuseConsent;

/// What the backend found out about the proof a video carries.
enum ProofVerdict {
  /// It checked the proof and accepts it.
  verified,

  /// It checked the proof and does not accept it.
  rejected,

  /// It has not judged the proof, only noted which parts the post carries.
  undecided,
}

/// Compact backend-computed ProofMode verification result for feed/list rows.
@immutable
class ProofVerificationSummary {
  const ProofVerificationSummary({
    required this.status,
    required this.version,
    this.level,
    this.checkedAt,
    this.checks = const {},
  });

  factory ProofVerificationSummary.fromJson(Map<String, dynamic> json) {
    final rawChecks = json['checks'];
    final checks = rawChecks is Map<String, dynamic>
        ? rawChecks.map(
            (key, value) => MapEntry(key, value is bool ? value : null),
          )
        : const <String, bool?>{};

    final checkedAt = json['checked_at'];
    final checkedAtSeconds = checkedAt is num ? checkedAt.toInt() : null;
    final version = json['version'];
    return ProofVerificationSummary(
      status: json['status']?.toString() ?? 'unknown',
      level: json['level']?.toString(),
      checkedAt: checkedAtSeconds == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(
              checkedAtSeconds * 1000,
              isUtc: true,
            ),
      version: version is num ? version.toInt() : 0,
      checks: checks,
    );
  }

  /// The summary in a row's `proof` field, or null when the row has none.
  static ProofVerificationSummary? maybeFromJson(Object? json) =>
      json is Map<String, dynamic>
      ? ProofVerificationSummary.fromJson(json)
      : null;

  final String status;
  final String? level;
  final DateTime? checkedAt;
  final int version;
  final Map<String, bool?> checks;

  bool get isUnknown => status == 'unknown';
  bool get isInvalid => status == 'invalid';
  bool get isPresent => status == 'present';
  bool get isVerified => status == 'verified';

  /// What this answer says about the proof as a whole.
  ///
  /// `present` and `unknown` leave it open, unless a single check failed. Any
  /// other status than `verified` is a rejection, including one this version
  /// does not know.
  ProofVerdict get verdict {
    if (isVerified) return ProofVerdict.verified;
    final isOpen = (isPresent || isUnknown) && !hasFailedCheck;
    return isOpen ? ProofVerdict.undecided : ProofVerdict.rejected;
  }

  /// Whether the backend checked a part of the proof and it did not pass.
  bool get hasFailedCheck =>
      proofmodeParseOk == false ||
      pgpSignatureValid == false ||
      deviceAttestationValid == false ||
      c2paManifestValid == false;

  bool get canUseAsProofSignal => isPresent || isVerified;
  bool get hasUsableProofmode =>
      canUseAsProofSignal &&
      proofmodePresent == true &&
      proofmodeParseOk != false;
  bool get hasUsableDeviceAttestation =>
      canUseAsProofSignal &&
      deviceAttestationPresent == true &&
      deviceAttestationValid != false;
  bool get hasUsablePgpSignature =>
      canUseAsProofSignal &&
      pgpSignaturePresent == true &&
      pgpSignatureValid != false;
  bool get hasUsableC2paManifest =>
      canUseAsProofSignal &&
      c2paManifestPresent == true &&
      c2paManifestValid != false;
  bool get hasProofSignal =>
      hasUsableProofmode ||
      hasUsableDeviceAttestation ||
      hasUsablePgpSignature ||
      hasUsableC2paManifest;
  bool get shouldShowBasicProofTier =>
      hasProofSignal && level != 'verified_mobile' && level != 'verified_web';

  bool? get proofmodePresent => checks['proofmode_present'];
  bool? get proofmodeParseOk => checks['proofmode_parse_ok'];
  bool? get pgpSignaturePresent => checks['pgp_signature_present'];
  bool? get pgpSignatureValid => checks['pgp_signature_valid'];
  bool? get deviceAttestationPresent => checks['device_attestation_present'];
  bool? get deviceAttestationValid => checks['device_attestation_valid'];
  bool? get c2paManifestPresent => checks['c2pa_manifest_present'];
  bool? get c2paManifestValid => checks['c2pa_manifest_valid'];

  Map<String, dynamic> toJson() => <String, dynamic>{
    'status': status,
    'level': level,
    'checked_at': checkedAt == null
        ? null
        : checkedAt!.millisecondsSinceEpoch ~/ 1000,
    'version': version,
    'checks': checks,
  };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProofVerificationSummary &&
        other.status == status &&
        other.level == level &&
        other.checkedAt == checkedAt &&
        other.version == version &&
        _nullableBoolMapEquals(other.checks, checks);
  }

  @override
  int get hashCode {
    final checkHashes =
        checks.entries
            .map((entry) => Object.hash(entry.key, entry.value))
            .toList()
          ..sort();
    return Object.hash(
      status,
      level,
      checkedAt,
      version,
      Object.hashAll(checkHashes),
    );
  }
}

bool _nullableBoolMapEquals(
  Map<String, bool?> first,
  Map<String, bool?> second,
) {
  if (identical(first, second)) return true;
  if (first.length != second.length) return false;
  for (final entry in first.entries) {
    if (!second.containsKey(entry.key) || second[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

/// Represents a video event (NIP-71 compliant kinds 22, 34236)
@immutable
class VideoEvent {
  // approved, flagged, etc.

  /// Normalizes the free-text fields to well-formed UTF-16.
  ///
  /// Same display boundary as the `UserProfile` constructor: note content and
  /// titles arrive as remote relay text, and a lone surrogate anywhere in
  /// them throws `Invalid argument(s): string is not well-formed UTF-16` out
  /// of the native paragraph builder. The [displayContent] / [displayTitle]
  /// getters below still apply the combining-character cap for rendering,
  /// but they cannot be the crash boundary on their own because callers
  /// legitimately read the raw fields too — `VideoPerformance.fromVideo`
  /// renders `title` straight from the model, and measurement passes never
  /// reach a display getter at all.
  ///
  /// [content] and [altText] are round-tripped back to relays on the
  /// metadata-edit and subtitle-republish paths, so sanitizing them does
  /// rewrite what gets re-signed. That is deliberate: `Event._getId` runs
  /// `json.encode` before `utf8.encode`, and that escapes an unpaired
  /// surrogate as the six literal characters `\ud83d` rather than
  /// substituting for it, so what we re-sign today re-poisons every client
  /// that parses it back. The combining-character cap is a different case —
  /// it would rewrite valid text a user typed — and stays on the display
  /// getters for that reason.
  ///
  /// [hashtags] is sanitized element-wise for the same reason: `t` tag values
  /// are free-form relay text and every hashtag chip renders one verbatim.
  ///
  /// The remaining identifier, URL, and tag fields are left untouched — they
  /// are either hex (`id`, `pubkey`, `sha256`) or structural. [categories] is
  /// derived locally and is always empty for relay-sourced events.
  VideoEvent({
    required this.id,
    required this.pubkey,
    required this.createdAt,
    required String content,
    required this.timestamp,
    this.eventCreatedAt,
    String? title,
    this.videoUrl,
    this.thumbnailUrl,
    this.duration,
    this.dimensions,
    this.mimeType,
    this.sha256,
    this.fileSize,
    List<String> hashtags = const [],
    this.categories = const [],
    this.homePlacement,
    this.publishedAt,
    this.rawTags = const {},
    this.vineId,
    this.addressableDTag,
    this.group,
    String? altText,
    this.blurhash,
    this.isRepost = false,
    this.reposterId,
    this.reposterPubkey,
    this.reposterPubkeys,
    this.repostedAt,
    this.isFlaggedContent = false,
    this.moderationStatus,
    this.originalLoops,
    this.liveLoops,
    this.loopCountSnapshot,
    this.originalLikes,
    this.originalComments,
    this.originalReposts,
    this.expirationTimestamp,
    this.audioEventId,
    this.audioEventRelay,
    this.nostrLikeCount,
    this.nostrCommentCount,
    this.nostrRepostCount,
    String? authorName,
    this.authorAvatar,
    this.collaboratorPubkeys = const [],
    this.inspiredByVideo,
    this.inspiredByNpub,
    this.inspiredByPubkeys = const [],
    this.clipSourceCredits = const [],
    this.nostrEventTags = const [],
    List<String>? linkUrls,
    List<VideoStickerRegion>? stickerRegions,
    this.textTrackRef,
    this.textTrackRefs = const [],
    this.textTrackContent,
    this.textTrackLang,
    this.contentWarningLabels = const [],
    this.moderationLabels = const [],
    this.warnLabels = const [],
    this.proofSummary,
    this.isVerifiedArchive = false,
    this.isArchiveVerificationUnknown = false,
    this.archiveAudioReuseEnabled = false,
    this.eventKind,
    this.sourceRelay,
    String? seriesCoordinate,
  }) : linkUrls = linkUrls ?? linkUrlsFromTags(nostrEventTags),
       seriesCoordinate =
           _ownSeriesCoordinate(seriesCoordinate, authorPubkey: pubkey) ??
           _seriesCoordinateFromTags(nostrEventTags, authorPubkey: pubkey),
       stickerRegions =
           stickerRegions ?? VideoStickerRegion.fromTags(nostrEventTags),
       content = sanitizeUtf16(content),
       title = sanitizeUtf16OrNull(title),
       altText = sanitizeUtf16OrNull(altText),
       authorName = sanitizeUtf16OrNull(authorName),
       hashtags = sanitizeUtf16List(hashtags);

  /// Reconstructs a [VideoEvent] from a map produced by [toJson].
  ///
  /// Inverse of [toJson], used to rehydrate cached feed snapshots.
  ///
  /// `moderationLabels` is persisted and restored because it is a hard
  /// content-filter "hide" signal — dropping it would let a moderated video
  /// slip through the content-preference filter on cold start when the user's
  /// preferences changed between sessions. The remaining omitted fields
  /// (`nostrEventTags`, `warnLabels`) fall back to their defaults: `warnLabels`
  /// is recomputed by the warning-labels resolver on read, and `nostrEventTags`
  /// is heavy republishing state the content-label path does not consult.
  factory VideoEvent.fromJson(Map<String, dynamic> json) {
    List<String> stringList(Object? value) =>
        (value as List<dynamic>?)?.map((e) => e.toString()).toList() ??
        const [];
    int? optInt(Object? value) => (value as num?)?.toInt();
    DateTime? optDate(Object? value) =>
        value == null ? null : DateTime.parse(value as String);

    final snapshot = json['loopCountSnapshot'];
    final createdAt = optInt(json['createdAt']) ?? 0;
    final timestamp = json['timestamp'];
    final textTrackRef = json['textTrackRef'] as String?;
    final textTrackRefs = stringList(json['textTrackRefs']);
    final rawTags =
        (json['rawTags'] as Map<String, dynamic>?)?.map(
          (key, value) => MapEntry(key, value.toString()),
        ) ??
        const <String, String>{};
    final cachedWarningLabels = stringList(
      json['contentWarningLabels'],
    ).where((label) => label.trim().isNotEmpty);
    final cachedWarningReason = rawTags['content-warning'];
    // Older snapshots kept the raw tag but omitted a bare warning from the
    // parsed labels, or saved a whitespace-only reason as an unknown label.
    final contentWarningLabels =
        cachedWarningReason != null && cachedWarningReason.trim().isEmpty
        ? {...cachedWarningLabels, genericContentWarningLabel}.toList()
        : cachedWarningLabels.toList();
    final persistedAddressableDTag = json['addressableDTag'] as String?;
    final rawDTag = rawTags['d'];
    return VideoEvent(
      id: json['id'] as String? ?? '',
      pubkey: json['pubkey'] as String? ?? '',
      createdAt: createdAt,
      content: json['content'] as String? ?? '',
      timestamp: timestamp is String
          ? DateTime.parse(timestamp)
          : DateTime.fromMillisecondsSinceEpoch(createdAt * 1000, isUtc: true),
      title: json['title'] as String?,
      videoUrl: json['videoUrl'] as String?,
      thumbnailUrl: _usableThumbnailUrl(json['thumbnailUrl']),
      duration: optInt(json['duration']),
      dimensions: json['dimensions'] as String?,
      mimeType: json['mimeType'] as String?,
      sha256: json['sha256'] as String?,
      fileSize: optInt(json['fileSize']),
      hashtags: stringList(json['hashtags']),
      categories: stringList(json['categories']),
      eventCreatedAt: optInt(json['eventCreatedAt']),
      publishedAt: json['publishedAt'] as String?,
      rawTags: rawTags,
      vineId: json['vineId'] as String?,
      addressableDTag:
          persistedAddressableDTag != null &&
              persistedAddressableDTag.isNotEmpty
          ? persistedAddressableDTag
          : rawDTag != null && rawDTag.isNotEmpty
          ? rawDTag
          : null,
      group: json['group'] as String?,
      altText: json['altText'] as String?,
      blurhash: json['blurhash'] as String?,
      isRepost: json['isRepost'] as bool? ?? false,
      reposterId: json['reposterId'] as String?,
      reposterPubkey: json['reposterPubkey'] as String?,
      reposterPubkeys: json['reposterPubkeys'] == null
          ? null
          : stringList(json['reposterPubkeys']),
      repostedAt: optDate(json['repostedAt']),
      isFlaggedContent: json['isFlaggedContent'] as bool? ?? false,
      moderationStatus: json['moderationStatus'] as String?,
      originalLoops: optInt(json['originalLoops']),
      liveLoops: optInt(json['liveLoops']),
      loopCountSnapshot: switch (snapshot) {
        {'count': final int count, 'fetchedAt': final String date} => (
          count: count,
          fetchedAt: DateTime.parse(date),
        ),
        _ => null,
      },
      originalLikes: optInt(json['originalLikes']),
      originalComments: optInt(json['originalComments']),
      originalReposts: optInt(json['originalReposts']),
      expirationTimestamp: optInt(json['expirationTimestamp']),
      audioEventId: json['audioEventId'] as String?,
      audioEventRelay: json['audioEventRelay'] as String?,
      nostrLikeCount: optInt(json['nostrLikeCount']),
      nostrCommentCount: optInt(json['nostrCommentCount']),
      nostrRepostCount: optInt(json['nostrRepostCount']),
      authorName: json['authorName'] as String?,
      authorAvatar: json['authorAvatar'] as String?,
      collaboratorPubkeys: stringList(json['collaboratorPubkeys']),
      linkUrls: stringList(json['linkUrls']),
      stickerRegions: [
        for (final tag in (json['stickerRegions'] as List<dynamic>?) ?? [])
          ?VideoStickerRegion.fromTag(stringList(tag)),
      ],
      inspiredByVideo: json['inspiredByVideo'] == null
          ? null
          : InspiredByInfo.fromJson(
              json['inspiredByVideo'] as Map<String, dynamic>,
            ),
      inspiredByNpub: json['inspiredByNpub'] as String?,
      inspiredByPubkeys:
          (json['inspiredByPubkeys'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          const [],
      clipSourceCredits: ClipSourceCredit.listFromJson(
        json['clipSourceCredits'],
      ),
      textTrackRef: textTrackRef,
      textTrackRefs: textTrackRefs.isNotEmpty
          ? textTrackRefs
          : [if (textTrackRef != null && textTrackRef.isNotEmpty) textTrackRef],
      textTrackContent: json['textTrackContent'] as String?,
      textTrackLang: json['textTrackLang'] as String?,
      contentWarningLabels: contentWarningLabels,
      moderationLabels: stringList(json['moderationLabels']),
      eventKind: optInt(json['eventKind']),
      sourceRelay: json['sourceRelay'] as String?,
      seriesCoordinate: json['seriesCoordinate'] as String?,
      proofSummary: json['proofSummary'] == null
          ? null
          : ProofVerificationSummary.fromJson(
              json['proofSummary'] as Map<String, dynamic>,
            ),
      isVerifiedArchive: json['isVerifiedArchive'] as bool? ?? false,
      isArchiveVerificationUnknown:
          json['isArchiveVerificationUnknown'] as bool? ?? false,
      archiveAudioReuseEnabled:
          json['archiveAudioReuseEnabled'] as bool? ?? false,
    );
  }

  /// Create VideoEvent from Nostr event
  ///
  /// [permissive] - When true, accepts all NIP-71 video kinds (21, 22, 34235,
  /// 34236) instead of just kind 34236. Use this when parsing videos from
  /// external sources like curated lists created by other clients.
  factory VideoEvent.fromNostrEvent(Event event, {bool permissive = false}) {
    final isValid = permissive
        ? NIP71VideoKinds.isAcceptableVideoKind(event.kind)
        : NIP71VideoKinds.isVideoKind(event.kind);

    if (!isValid) {
      final acceptedKinds = permissive
          ? NIP71VideoKinds.getAllAcceptableVideoKinds()
          : NIP71VideoKinds.getAllVideoKinds();
      throw ArgumentError(
        'Event must be a NIP-71 video kind (${acceptedKinds.join(', ')})',
      );
    }

    final rawTags = <String, String>{};
    final hashtags = <String>[];
    final videoUrlCandidates = <String>[]; // Collect all video URL candidates
    String? videoUrl;
    String? thumbnailUrl;
    String? title;
    int? duration;
    String? dimensions;
    String? mimeType;
    String? sha256;
    int? fileSize;
    String? publishedAt;
    String? vineId;
    String? group;
    String? altText;
    String? blurhash;
    int? originalLoops;
    int? originalLikes;
    int? originalComments;
    int? originalReposts;
    int? expirationTimestamp;
    final audioReference = videoAudioReferenceFromTags(event.tags);
    var sourceRelay = videoSourceRelayFromTags(event.tags);
    String? addressableDTag;
    final collaboratorPubkeys = <String>[];
    final attribution = VideoEventAttribution.fromTags(
      event.tags,
      authorPubkey: event.pubkey,
    );
    final textTrackRefsLocal = <String>[];
    String? textTrackLangLocal;
    final contentWarningLabels = <String>[];

    // Parse event tags according to NIP-71
    // Handle both List<String> and List<dynamic>
    // from different nostr implementations
    for (var i = 0; i < event.tags.length; i++) {
      final tagRaw = event.tags[i];
      if ((tagRaw as List).isEmpty) continue;

      // Convert List<dynamic> to List<String> safely
      final tag = tagRaw.map((e) => e).toList();

      final tagName = tag[0];
      final tagValue = (tag.length > 1) ? tag[1] : '';

      switch (tagName) {
        case 'url':
          // Check if this is a valid video URL
          if (tagValue.isNotEmpty &&
              VideoUrlResolver.isValidVideoUrl(tagValue)) {
            videoUrlCandidates.add(VideoUrlResolver.fixOpenvineTypo(tagValue));
          }
        case 'streaming':
          // Handle streaming tag with HLS/DASH URLs
          // Format: ["streaming", "url", "format"] e.g., ["streaming", "https://cdn.divine.video/.../video.m3u8", "hls"]
          if (tagValue.isNotEmpty &&
              VideoUrlResolver.isValidVideoUrl(tagValue)) {
            videoUrlCandidates.add(tagValue);
          }
        case 'imeta':
          // Parse imeta tag which contains comma-separated metadata
          // Ensure we have a List<String> for the parser
          final iMetaTag = List<String>.from(tag);
          parseImetaTag(iMetaTag, (key, value) {
            switch (key) {
              case 'url':
                // Check if this is a valid video URL and add to candidates
                if (value.isNotEmpty &&
                    VideoUrlResolver.isValidVideoUrl(value)) {
                  videoUrlCandidates.add(
                    VideoUrlResolver.fixOpenvineTypo(value),
                  );
                }
              // POSTEL'S LAW: Accept various video URL keys that
              // different clients may use
              case 'hls':
              case 'dash':
              case 'stream':
              case 'streaming':
              case 'fallback':
              case 'mp4':
              case 'video':
                // Alternative video URL keys - add as candidates if valid
                if (value.isNotEmpty &&
                    VideoUrlResolver.isValidVideoUrl(value)) {
                  videoUrlCandidates.add(value);
                }
              case 'm':
                mimeType ??= value;
              case 'x':
                sha256 ??= value;
              case 'size':
                fileSize ??= int.tryParse(value);
              case 'dim':
                dimensions ??= value;
              case 'thumb':
                final thumbnail = _usableThumbnailUrl(value);
                if (thumbnail != null) {
                  thumbnailUrl ??= thumbnail;
                }
              case 'image':
                // NIP-92 uses 'image' for thumbnail in imeta
                final thumbnail = _usableThumbnailUrl(value);
                if (thumbnail != null) {
                  thumbnailUrl ??= thumbnail;
                }
              case 'blurhash':
                // Blurhash for progressive loading
                blurhash ??= value;
              case 'duration':
                final parsedDuration = double.tryParse(value);
                if (parsedDuration != null && parsedDuration.isFinite) {
                  duration ??= parsedDuration.round();
                }
            }
          });
        case 'title':
          title = tagValue as String?;
        case 'published_at':
          publishedAt = tagValue as String?;
        case 'duration':
          duration = int.tryParse(tagValue);
        case 'dim':
          dimensions = tagValue as String?;
        case 'm':
          mimeType = tagValue as String?;
        case 'x':
          sha256 = tagValue as String?;
        case 'size':
          fileSize = int.tryParse(tagValue);
        case 'thumb':
          // Thumbnail URL - prefer static thumbnails for grid display
          final thumbnail = _usableThumbnailUrl(tagValue);
          if (thumbnail != null) {
            thumbnailUrl = thumbnail;
          }
        case 'preview':
          // Animated GIF preview - store separately, don't use as main
          // thumbnail. GIFs auto-play and would make the grid look chaotic.
          // We could use this for hover effects or preview on long-press.
          if (tagValue.isNotEmpty && tagValue.endsWith('.gif')) {
            // Store in tags for potential future use
            rawTags['preview_gif'] = tagValue;
          }
        case 'image':
          // Alternative to 'thumb' tag - some clients use 'image' instead
          final thumbnail = _usableThumbnailUrl(tagValue);
          if (thumbnail != null) {
            thumbnailUrl ??= thumbnail;
          }
        case 'd':
          // Replaceable event ID - original vine ID
          vineId = tagValue as String?;
          addressableDTag = tagValue as String?;
        case 'vine_id':
          // Some clients use 'vine_id' instead of 'd' for the original Vine ID
          vineId ??= tagValue as String?;
        case 'h':
          // Group/community tag
          group = tagValue as String?;
        case 'alt':
          // Accessibility text
          altText = tagValue as String?;
        case 'blurhash':
          // Blurhash for progressive image loading
          blurhash = tagValue as String?;
        case 'loops':
          // Original loop count from classic Vine
          originalLoops = int.tryParse(tagValue);
        case 'likes':
          // Original like count from classic Vine
          originalLikes = int.tryParse(tagValue);
        case 'comments':
          // Original comment count from classic Vine
          originalComments = int.tryParse(tagValue);
        case 'reposts':
          // Original repost count from classic Vine
          originalReposts = int.tryParse(tagValue);
        case 'expiration':
          // NIP-40 expiration timestamp (Unix timestamp in seconds)
          expirationTimestamp = int.tryParse(tagValue);
        case 't':
          if (tagValue.isNotEmpty) {
            hashtags.add(tagValue);
          }
        case 'r':
          // NIP-25 reference - might contain media URLs. Also handle "r" tags
          // with type annotation (e.g., ["r", "url", "video"])
          if (tagValue.startsWith('wss://') || tagValue.startsWith('ws://')) {
            break;
          }
          if (tag.length >= 3) {
            final url = tagValue;
            final type = tag[2];

            if (type == 'video' &&
                url.isNotEmpty &&
                VideoUrlResolver.isValidVideoUrl(url)) {
              videoUrl ??= url;
            } else if (type == 'thumbnail' &&
                _usableThumbnailUrl(url) != null &&
                !url.contains('picsum.photos')) {
              thumbnailUrl ??= url;
            }
          } else if (tagValue.isNotEmpty &&
              VideoUrlResolver.isValidVideoUrl(tagValue)) {
            // Fallback: if no type annotation, treat as video URL
            videoUrlCandidates.add(tagValue);
          }
        case 'e':
          // Also check if it's a media URL in disguise (legacy behavior)
          if (tagValue.isNotEmpty &&
              VideoUrlResolver.isValidVideoUrl(tagValue)) {
            videoUrlCandidates.add(tagValue);
          }
        case 'i':
          // External identity - sometimes used for media
          if (tagValue.isNotEmpty &&
              VideoUrlResolver.isValidVideoUrl(tagValue)) {
            videoUrlCandidates.add(tagValue);
          }
        case 'p':
          // Divine collaborator p-tag convention on NIP-71 video events:
          // ["p", "<pubkey>", "<relay>", "collaborator"]
          final normalizedPubkey = tagValue.toLowerCase();
          final normalizedAuthorPubkey = event.pubkey.toLowerCase();
          if (normalizedPubkey.isNotEmpty &&
              normalizedPubkey != normalizedAuthorPubkey) {
            final role = tag.length >= 4 ? tag[3].toLowerCase() : null;
            if (role == 'collaborator' &&
                !collaboratorPubkeys.contains(normalizedPubkey)) {
              collaboratorPubkeys.add(normalizedPubkey);
            }
          }
        case 'content-warning':
        case 'l':
          final label = creatorContentWarningForTag(tag);
          if (label != null && !contentWarningLabels.contains(label)) {
            contentWarningLabels.add(label);
          }
        case 'text-track':
          // Subtitle/caption track reference
          // Format: ['text-track', '<coords-or-url>', '<relay>', 'captions',
          //          '<lang>']
          // Playback falls back through these refs in order, so a chapters
          // or metadata track must not become one.
          if (!isCaptionTextTrackType(tag.length > 3 ? tag[3] : null)) break;
          if (tagValue.isNotEmpty) {
            textTrackRefsLocal.add(tagValue);
          }
          // The trailing element carries the track language; the first one
          // wins, matching `textTrackRef` mirroring the first ref.
          if (textTrackLangLocal == null && tag.length > 4) {
            final rawLang = tag[4].trim();
            if (rawLang.isNotEmpty) {
              textTrackLangLocal = rawLang.split('-').first;
            }
          }
        default:
          // POSTEL'S LAW: Check if any unknown tag contains a valid video URL
          if (tagValue.isNotEmpty &&
              VideoUrlResolver.isValidVideoUrl(tagValue)) {
            videoUrlCandidates.add(tagValue);
          }
      }

      // Store all tags for potential future use
      rawTags[tagName] = tagValue;
    }

    // Resolve the Inspired By person from the trailing NIP-27 attribution
    // line the publisher appends ("Inspired by nostr:npub1...").
    final inspiredByNpub = inspiredByNpubFromContent(event.content);

    final createdAtTimestamp = event.createdAt is DateTime
        ? (event.createdAt as DateTime).millisecondsSinceEpoch ~/ 1000
        : int.tryParse(event.createdAt.toString()) ?? 0;

    final publishedAtTimestamp = int.tryParse(publishedAt ?? '');
    final effectiveTimestamp = publishedAtTimestamp ?? createdAtTimestamp;

    // POSTEL'S LAW: Be liberal in what you accept
    // Apply comprehensive fallback logic to find video URLs
    if (videoUrl == null || videoUrl.isEmpty) {
      videoUrl = VideoUrlResolver.extractVideoUrlFromContent(event.content);
    }

    // Select best video URL from all candidates
    if (videoUrlCandidates.isNotEmpty) {
      videoUrl = VideoUrlResolver.selectBestVideoUrl(videoUrlCandidates);
    } else {
      // If no candidates found, use the old fallback method
      videoUrl = VideoUrlResolver.findAnyVideoUrlInTags(event.tags);
    }

    // Note: Removed Classic Vine hardening that was forcing api.openvine.co
    // URLs. The URL selection logic above now properly handles cdn.divine.video
    // URLs from imeta tags.

    // If we still have a broken apt.openvine.co URL, fix it
    if (videoUrl?.contains('apt.openvine.co') ?? false) {
      videoUrl = VideoUrlResolver.fixOpenvineTypo(videoUrl!);
    }

    // Use 'd' tag if available, otherwise fallback to event ID
    // Many relays don't include 'd' tags on NIP-71 addressable events
    if (vineId == null || vineId.isEmpty) {
      vineId = event.id; // Use event ID as unique identifier
    }

    if (sourceRelay == null) {
      for (final source in event.sources) {
        final trimmed = source.trim();
        if (trimmed.isNotEmpty) {
          sourceRelay = trimmed;
          break;
        }
      }
    }

    return VideoEvent(
      id: event.id,
      pubkey: event.pubkey,
      createdAt: effectiveTimestamp,
      content: event.content,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        effectiveTimestamp * 1000,
        isUtc: true,
      ),
      title: title,
      videoUrl: videoUrl,
      thumbnailUrl: thumbnailUrl,
      duration: duration,
      dimensions: dimensions,
      mimeType: mimeType,
      sha256: sha256,
      fileSize: fileSize,
      hashtags: hashtags,
      eventCreatedAt: createdAtTimestamp,
      publishedAt: publishedAt,
      rawTags: rawTags,
      vineId: vineId,
      addressableDTag: addressableDTag != null && addressableDTag.isNotEmpty
          ? addressableDTag
          : null,
      group: group,
      altText: altText,
      blurhash: blurhash,
      originalLoops: originalLoops,
      originalLikes: originalLikes,
      originalComments: originalComments,
      originalReposts: originalReposts,
      expirationTimestamp: expirationTimestamp,
      audioEventId: audioReference?.id,
      audioEventRelay: audioReference?.relay,
      collaboratorPubkeys: collaboratorPubkeys,
      inspiredByVideo: attribution.inspiredByVideo,
      inspiredByNpub: inspiredByNpub,
      inspiredByPubkeys: attribution.inspiredByPubkeys,
      clipSourceCredits: attribution.clipSourceCredits,
      nostrEventTags: event.tags
          .map((t) => (t as List).map((e) => e.toString()).toList())
          .toList(),
      textTrackRef: textTrackRefsLocal.isNotEmpty
          ? textTrackRefsLocal.first
          : null,
      textTrackRefs: textTrackRefsLocal,
      textTrackLang: textTrackLangLocal,
      contentWarningLabels: contentWarningLabels,
      eventKind: event.kind,
      sourceRelay: sourceRelay,
    );
  }

  final String id;
  final String pubkey;
  final int createdAt;

  /// The Nostr event's own `created_at`, in seconds.
  ///
  /// Null when this instance was not built from a relay event; prefer
  /// [nostrCreatedAt], which falls back to [createdAt].
  final int? eventCreatedAt;

  final String content;
  final String? title;
  final String? videoUrl;
  final String? thumbnailUrl;
  final int? duration; // in seconds
  final String? dimensions; // WIDTHxHEIGHT
  final String? mimeType;
  final String? sha256;
  final int? fileSize;
  final List<String> hashtags;

  /// VLM-classified category names from Funnelcake (e.g., "animals", "music").
  ///
  // TODO(api): Populate from Funnelcake once the API returns per-video
  // categories. Currently always empty for relay-sourced events.
  final List<String> categories;

  /// Request-scoped Home attribution. Never serialized into an event or
  /// persisted in a feed resume snapshot.
  final ({bool runway, bool cold})? homePlacement;

  final DateTime timestamp;
  final String? publishedAt;
  final Map<String, String> rawTags;

  // Vine-specific fields from NIP-71 spec
  final String? vineId; // 'd' tag - original vine ID for replaceable events

  /// The real NIP-33 `d` tag value carried by this event.
  ///
  /// Null when the source event or REST row had no non-empty `d` tag. Unlike
  /// [vineId], this is never filled from `vine_id` and never falls back to the
  /// event id, so protocol coordinate builders can distinguish a missing `d`.
  final String? addressableDTag;

  final String? group; // 'h' tag - group/community identification
  final String? altText; // 'alt' tag - accessibility text
  final String? blurhash; // 'blurhash' tag - for progressive image loading

  /// The NIP-71 event kind this video was parsed from (22, 34236, …).
  ///
  /// Preserved so consumers (e.g. building a NIP-18 `q` citation in a DM) can
  /// distinguish an addressable event (`naddr`/coordinate) from a regular one
  /// (`nevent`/id). Null for events rehydrated from pre-migration caches; use
  /// [shareKind] for a safe value.
  final int? eventKind;

  /// A relay hint (`wss://`/`ws://`) where this event was advertised or
  /// received. Prefers an `r` tag when present, then falls back to SDK
  /// receive-source metadata. Used as a relay hint when citing the video.
  final String? sourceRelay;

  // Repost metadata fields
  final bool isRepost;
  final String? reposterId;
  final String? reposterPubkey; // Singular for backward compatibility
  final List<String>? reposterPubkeys; // Plural for multiple reposters
  final DateTime? repostedAt;

  // Content moderation fields
  final bool
  isFlaggedContent; // Content flagged as potentially adult/inappropriate
  final String? moderationStatus;

  // Original Vine metrics (from imported data)
  final int? originalLoops; // Original loop count from classic Vine

  /// Loops counted on Divine, without the archived [originalLoops].
  final int? liveLoops;

  /// Reconciled playback total and fetch time from the bulk stats endpoint.
  final ({int count, DateTime fetchedAt})? loopCountSnapshot;
  final int? originalLikes; // Original like count from classic Vine
  final int? originalComments; // Original comment count from classic Vine
  final int? originalReposts; // Original repost count from classic Vine
  // NIP-40 expiration timestamp (Unix timestamp in seconds)
  final int? expirationTimestamp;

  // Audio reference fields (Kind 1063 audio events)
  /// Event ID of referenced audio track (Kind 1063)
  final String? audioEventId;

  /// Optional relay hint for fetching the audio event
  final String? audioEventRelay;

  // Live engagement metrics from Nostr
  /// Live like/reaction count from Nostr (updated in real-time)
  final int? nostrLikeCount;

  /// Live comment/reply count from Nostr/Funnelcake.
  final int? nostrCommentCount;

  /// Live repost count from Nostr/Funnelcake.
  final int? nostrRepostCount;

  // Author metadata from API (classic Vines)
  /// Author display name (from Funnelcake API for classic Viners)
  final String? authorName;

  /// Author avatar URL (from Funnelcake API for classic Viners)
  final String? authorAvatar;

  // Attribution fields (collaborators and Inspired By)
  /// Pubkeys of collaborators from Divine's collaborator-marked `p` tags.
  final List<String> collaboratorPubkeys;

  /// Reference to the video that inspired this one (a-tag with 34236: prefix).
  final InspiredByInfo? inspiredByVideo;

  /// NIP-27 npub reference in content
  /// (Inspired By a person, not a specific video).
  final String? inspiredByNpub;

  /// Every creator credited by an `inspired-by`-marked `p` tag.
  ///
  /// The NIP-27 content line names only the first, for clients that render
  /// inline references; these tags carry the whole set and are what makes
  /// more than one creator creditable.
  final List<String> inspiredByPubkeys;

  /// Factual credits for clips reused from published videos.
  final List<ClipSourceCredit> clipSourceCredits;

  /// Original event tags as `List<List<String>>` for republishing.
  /// Preserved from the Nostr event so we can rebuild the event with new tags.
  final List<List<String>> nostrEventTags;

  /// Addressable coordinates or URL for text-track subtitle reference.
  /// Format: `39307:<pubkey>:subtitles:<video-d-tag>` or HTTP URL.
  final String? textTrackRef;

  /// All `text-track` references in tag order, for read-time fallback.
  /// `textTrackRef` mirrors the first entry for back-compat.
  final List<String> textTrackRefs;

  /// Embedded VTT content from funnelcake REST API (skips relay fetch).
  final String? textTrackContent;

  /// Source language of the subtitle track, as the bare BCP-47 primary subtag
  /// (`ja`, `de`) parsed from the `text-track` tag's trailing language element.
  ///
  /// `null` when no track carries a language. The viewer's translate decision
  /// compares this against their target language; a missing value means "show
  /// the original", never "translate".
  final String? textTrackLang;

  /// NIP-32 content-warning self-labels on this video.
  ///
  /// Parsed from `["l", "<label>", "content-warning"]` tags and
  /// `["content-warning", "<optional reason>"]` tags (reason-less or blank
  /// tags record `'content-warning'`). Empty if no warnings.
  final List<String> contentWarningLabels;

  /// ML-generated moderation labels from Funnelcake's classifier.
  ///
  /// These are separate from [contentWarningLabels] (author self-labels)
  /// because ML labels are noisy and should only trigger "hide" filtering,
  /// not "warn" blur overlays that block autoplay.
  final List<String> moderationLabels;

  /// Content warning labels that triggered the "warn" filter preference.
  ///
  /// Set during feed processing based on user's per-category filter settings.
  /// When non-empty, the video should be shown with a blur overlay.
  final List<String> warnLabels;

  /// Compact proof verification summary returned by Funnelcake REST feeds.
  final ProofVerificationSummary? proofSummary;

  /// Whether Funnelcake matched this exact event to its verified archive.
  ///
  /// This server-derived state is never read from Nostr tags and does not by
  /// itself express creator consent.
  final bool isVerifiedArchive;

  /// Whether Funnelcake could not check this event against its archive.
  ///
  /// True only for a Funnelcake row whose `verified_archive: false` came
  /// without an available archive snapshot, and for a [withArchiveClaim]
  /// copy. Relay-delivered events carry no row, so they stay false:
  /// unverified, not unknown.
  final bool isArchiveVerificationUnknown;

  /// Whether Funnelcake enables audio reuse for this verified classic Vine.
  ///
  /// Combined with [isVerifiedArchive], this grants reuse by default. Creator
  /// takedowns are separate server decisions refreshed at action time.
  final bool archiveAudioReuseEnabled;

  /// Generic `p` tags that mark users mentioned by this video.
  ///
  /// Collaborator `p` tags are intentionally excluded; those are rendered by
  /// [collaboratorPubkeys] and have separate confirmation semantics.
  List<String> get mentionedPubkeys {
    final seen = <String>{};
    final pubkeys = <String>[];

    for (final tag in nostrEventTags) {
      if (tag.length < 4 || tag[0] != 'p') continue;
      if (tag[3].toLowerCase() != 'mention') continue;

      final pubkey = tag[1].trim().toLowerCase();
      if (pubkey.isEmpty || pubkey == this.pubkey.toLowerCase()) continue;
      if (!seen.add(pubkey)) continue;

      pubkeys.add(pubkey);
    }

    return pubkeys;
  }

  /// The web pages the video links to, from its `r` tags marked
  /// [videoLinkTagMarker], in order and each once.
  ///
  /// Kept as its own field, read from [nostrEventTags] when the video is
  /// built, because a feed snapshot restored by [VideoEvent.fromJson] has no
  /// tags left to read it from.
  final List<String> linkUrls;

  /// The stickers a viewer can tap on the video, from its `sticker` tags.
  ///
  /// Kept as its own field for the same reason as [linkUrls].
  final List<VideoStickerRegion> stickerRegions;

  /// The address of the series this video says it is an episode of,
  /// `30005:<creator pubkey>:<series d-tag>`, or null when it names none.
  ///
  /// A usable address passed in wins, as an API row whose tags were left out
  /// must pass one; otherwise it is read from the `a` tag marked
  /// [videoSeriesTagMarker]. It is kept as its own field for the same reason
  /// as [linkUrls]. Only a well-formed address of a list by the video's own
  /// author counts. Whether that list exists, is marked as a series and holds
  /// this video is left to whoever shows the series.
  final String? seriesCoordinate;

  static final _seriesListAddress = RegExp(
    r'^30005:([0-9a-f]{64}):.+$',
    dotAll: true,
  );

  /// [coordinate] if it is a well-formed series address by [authorPubkey].
  static String? _ownSeriesCoordinate(
    String? coordinate, {
    required String authorPubkey,
  }) {
    if (coordinate == null) return null;
    final match = _seriesListAddress.firstMatch(coordinate);
    if (match == null || match[1] != authorPubkey.toLowerCase()) return null;
    return coordinate;
  }

  /// The first address in [tags] marked [videoSeriesTagMarker] that is a
  /// well-formed series address by [authorPubkey].
  static String? _seriesCoordinateFromTags(
    List<List<String>> tags, {
    required String authorPubkey,
  }) {
    for (final tag in tags) {
      if (tag.length < 4 || tag[0] != 'a' || tag[3] != videoSeriesTagMarker) {
        continue;
      }
      final coordinate = _ownSeriesCoordinate(
        tag[1],
        authorPubkey: authorPubkey,
      );
      if (coordinate != null) return coordinate;
    }
    return null;
  }

  /// The web pages [tags] link to: each `r` tag marked [videoLinkTagMarker],
  /// in order and once.
  ///
  /// Only http and https addresses count: a link sticker accepts nothing
  /// else, and a viewer is never handed another scheme to open.
  static List<String> linkUrlsFromTags(List<List<String>> tags) {
    final urls = <String>[];
    for (final tag in tags) {
      if (tag.length < 3 || tag[0] != 'r' || tag[2] != videoLinkTagMarker) {
        continue;
      }
      final uri = Uri.tryParse(tag[1].trim());
      if (uri == null ||
          !(uri.isScheme('https') || uri.isScheme('http')) ||
          uri.host.isEmpty) {
        continue;
      }
      final url = uri.toString();
      if (!urls.contains(url)) urls.add(url);
    }
    return urls;
  }

  /// The creator's audio-reuse marker without collapsing absent and false.
  ///
  /// Reads the editor-owned `allow_audio_reuse` marker. Prefers
  /// [nostrEventTags] but falls back to [rawTags], so the flag survives a
  /// JSON-cache round-trip — [nostrEventTags] is intentionally not persisted
  /// through `toJson`/`fromJson`, but [rawTags] is, which keeps the edit form
  /// from seeding the toggle `false` on a cache-rehydrated video.
  AudioReuseConsent get audioReuseConsent => _reuseConsent('allow_audio_reuse');

  /// Whether the creator explicitly marked this video's audio as reusable.
  bool get allowAudioReuse => audioReuseConsent == AudioReuseConsent.granted;

  /// The creator's `allow_video_reuse` marker, read like
  /// [audioReuseConsent] and recovered from [rawTags] the same way.
  ReuseConsent get videoReuseConsent => _reuseConsent('allow_video_reuse');

  /// Whether the creator has not declined others adding this video to their
  /// clips.
  ///
  /// An absent marker leaves the video open to reuse. A decline in any case
  /// (`false`, `FALSE`) or a value that is neither `true` nor `false` closes
  /// it, as an invalid `allow_audio_reuse` marker does for the sound.
  bool get allowVideoReuse => switch (videoReuseConsent) {
    ReuseConsent.granted || ReuseConsent.unspecified => true,
    ReuseConsent.declined || ReuseConsent.invalid => false,
  };

  ReuseConsent _reuseConsent(String tagName) =>
      ReuseConsent.fromMarker(_firstNostrTagValue(tagName));

  /// Whether this video has any content warnings.
  bool get hasContentWarning => contentWarningLabels.isNotEmpty;

  /// Whether this video should show a content warning overlay.
  bool get shouldShowWarning => warnLabels.isNotEmpty;

  /// Whether this video has subtitle/caption data available.
  ///
  /// Returns true if any subtitle source exists: embedded VTT content,
  /// a text-track reference (Kind 39307), or a sha256 hash (Blossom server
  /// auto-generates VTT at `{server}/{sha256}/vtt`).
  bool get hasSubtitles =>
      (textTrackRef != null && textTrackRef!.isNotEmpty) ||
      (textTrackContent != null && textTrackContent!.isNotEmpty) ||
      (sha256 != null && sha256!.isNotEmpty);

  /// Whether this video has collaborators.
  bool get hasCollaborators => collaboratorPubkeys.isNotEmpty;

  /// Every creator this video credits as inspiration, as lowercase hex
  /// pubkeys in attribution order: the inspiring video's creator, the NIP-27
  /// content reference, the `inspired-by` p-tags, then factual clip-source
  /// credits. Deduplicated; empty when the video credits nobody.
  ///
  /// NIP-22 replies keep content and legacy `inspired-by` p-tag credits in
  /// About, while their parent context replaces the inspiring-video credit.
  /// Clip-source credits stay on replies: they are factual provenance of
  /// footage inside the reply and the parent context does not cover them.
  List<String> get creditedInspiredByPubkeys {
    final pubkeys = <String>[];
    final seen = <String>{};

    void add(String? pubkey) {
      final normalized = pubkey?.trim().toLowerCase();
      if (normalized == null || normalized.isEmpty) return;
      if (seen.add(normalized)) pubkeys.add(normalized);
    }

    if (!isVideoReply) add(inspiredByVideo?.creatorPubkey);
    if (inspiredByNpub case final npub?) add(Nip19.decode(npub));
    inspiredByPubkeys.forEach(add);
    clipSourceCredits.map((credit) => credit.authorPubkey).forEach(add);
    return List.unmodifiable(pubkeys);
  }

  /// NIP-40: Check if this event has expired
  /// Returns true if expiration timestamp is set and current time >= expiration
  bool get isExpired {
    if (expirationTimestamp == null) return false;
    final nowTimestamp = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return nowTimestamp >= expirationTimestamp!;
  }

  /// Stable identifier for this video event.
  /// For addressable events (Kind 34236), returns the vineId (d tag).
  /// Falls back to event id for non-addressable events.
  String get stableId => vineId ?? id;

  /// The timestamp a NIP-09 deletion bound must be measured against:
  /// [eventCreatedAt] when known, else [createdAt].
  ///
  /// [createdAt] prefers the `published_at` tag, and an edit re-emits the
  /// original publication's value while minting a new event under the same
  /// `d` tag. Comparing that against a deletion request would treat a
  /// republished clip as older than the deletion and hide it for good.
  int get nostrCreatedAt => eventCreatedAt ?? createdAt;

  /// Best-effort NIP-71 kind for citing this video.
  ///
  /// Returns [eventKind] when known; otherwise infers from addressability —
  /// a present `d` tag implies the addressable short-video kind (34236), and
  /// its absence implies the regular short-video kind (22).
  int get shareKind =>
      eventKind ??
      (vineId != null
          ? NIP71VideoKinds.addressableShortVideo
          : NIP71VideoKinds.shortVideo);

  /// Whether this video is an addressable event (referenced by coordinate).
  bool get isAddressableShareKind =>
      shareKind == NIP71VideoKinds.addressableShortVideo ||
      shareKind == NIP71VideoKinds.addressableNormalVideo;

  /// Display-sanitized video content without wire-format attribution metadata.
  ///
  /// Computed once per instance: [content] is final, and the feed grid and
  /// player overlay read this on every rebuild.
  ///
  /// The sound credit lines go too: the sound pill and the About sheet show
  /// them, from [soundCredits].
  late final String displayContent = sanitizeForDisplay(
    stripSoundCredit(stripInspiredByAttribution(content)),
  );

  /// The credits for the Attribution-licensed sounds the publisher put at the
  /// end of [content], one per sound. Empty when there are none.
  late final List<SoundCredit> soundCredits = soundCreditsFromContent(
    content,
  );

  /// Display-sanitized video title. Returns `null` when no title is set.
  String? get displayTitle => title != null ? sanitizeForDisplay(title!) : null;

  /// Title to show above the description in surfaces that render both.
  ///
  /// Returns `null` for recovered original Vines that have a description:
  /// Vine had a single caption field, so the archive import copied it into
  /// both [title] and [content], and showing both would repeat the caption.
  String? get captionTitle =>
      isOriginalVine && displayContent.trim().isNotEmpty ? null : displayTitle;

  static final _lineBreak = RegExp('\r\n?|\n');
  static final _lineToken = RegExp(r'\S+');
  static final _hashtagToken = RegExp(r'^#([^#]+)$');

  /// [displayContent] without the hashtags it repeats from [chips], for
  /// surfaces that show those hashtags as chips.
  ///
  /// A line made up entirely of [chips] is dropped, which removes the line the
  /// Vine archive import appends with the caption's hashtags. For an imported
  /// Vine ([isOriginalVine]) the hashtags on such a line are also dropped
  /// where they end another line, such as the caption's closing tags, so a
  /// Vine caption whose last word is one of them loses it. Any other caption
  /// keeps every word of its remaining lines. A dropped line between two blank
  /// lines takes one of them along; everything else is returned trimmed and
  /// otherwise as written.
  String descriptionWithoutRepeatedChips(Iterable<String> chips) {
    final chipSet = {for (final tag in chips) tag.toLowerCase()};
    final lines = [
      for (final (text, lineBreak) in _linesOf(displayContent))
        (text, lineBreak, _lineToken.allMatches(text).toList()),
    ];
    final repeated = {
      for (final (_, _, tokens) in lines)
        if (tokens.isNotEmpty &&
            tokens.every((token) => _isChipHashtag(token[0]!, chipSet)))
          for (final token in tokens) token[0]!.substring(1).toLowerCase(),
    };
    final kept = StringBuffer();
    var lastKeptBlank = false;
    var dropBlankLine = false;
    for (final (text, lineBreak, tokens) in lines) {
      final isBlank = tokens.isEmpty;
      var keep = tokens.length;
      while (keep > 0 && _isChipHashtag(tokens[keep - 1][0]!, repeated)) {
        keep--;
      }
      if (!isBlank && keep == 0) {
        dropBlankLine = lastKeptBlank;
        continue;
      }
      if (dropBlankLine && isBlank) {
        dropBlankLine = false;
        continue;
      }
      dropBlankLine = false;
      lastKeptBlank = isBlank;
      kept
        ..write(
          isOriginalVine && keep < tokens.length
              ? text.substring(0, tokens[keep - 1].end)
              : text,
        )
        ..write(lineBreak);
    }
    return kept.toString().trim();
  }

  /// Each line of [text] with the break that ends it, so kept lines can be
  /// joined back exactly as written.
  static Iterable<(String, String)> _linesOf(String text) sync* {
    var start = 0;
    for (final lineBreak in _lineBreak.allMatches(text)) {
      yield (text.substring(start, lineBreak.start), lineBreak[0]!);
      start = lineBreak.end;
    }
    yield (text.substring(start), '');
  }

  static bool _isChipHashtag(String token, Set<String> chips) {
    final match = _hashtagToken.firstMatch(token);
    return match != null && chips.contains(match[1]!.toLowerCase());
  }

  /// Zalgo-safe embedded author name for display.
  ///
  /// Returns `null` when no embedded author name is set. Profile display-name
  /// getters have their own sanitizer path.
  String? get displayAuthorName =>
      authorName != null ? sanitizeForDisplay(authorName!) : null;

  /// Root event id from an uppercase NIP-22 reply tag.
  ///
  /// Lowercase reply tags describe nearest-parent threading and mentions.
  /// Uppercase tags are the root reference, which is what the app needs for
  /// showing video replies in feeds and linking back to the original video.
  String? get replyRootEventId => _firstNostrTagValue('E');

  /// Root addressable id from an uppercase NIP-22 reply tag.
  ///
  /// Returns only NIP-71 video address tags so arbitrary non-video replies do
  /// not get treated as video replies by feed or comment UI.
  String? get replyRootAddressableId {
    final addressableId = _firstNostrTagValue('A');
    if (addressableId == null) return null;

    final kind = _kindFromAddressableId(addressableId);
    if (kind == null || !NIP71VideoKinds.isAcceptableVideoKind(kind)) {
      return null;
    }

    return addressableId;
  }

  /// Root Nostr kind from an uppercase NIP-22 reply tag.
  int? get replyRootKind {
    final explicitKind = int.tryParse(_firstNostrTagValue('K') ?? '');
    if (explicitKind != null) {
      return NIP71VideoKinds.isAcceptableVideoKind(explicitKind)
          ? explicitKind
          : null;
    }

    final addressableId = replyRootAddressableId;
    return addressableId == null ? null : _kindFromAddressableId(addressableId);
  }

  /// Whether this NIP-71 video is a reply to another NIP-71 video.
  bool get isVideoReply {
    final hasRootReference =
        replyRootEventId != null || replyRootAddressableId != null;
    if (!hasRootReference) return false;

    final kind = replyRootKind;
    return kind != null && NIP71VideoKinds.isAcceptableVideoKind(kind);
  }

  /// Best route id for opening the root video this event replies to.
  ///
  /// Addressable ids are preferred because kind 34236 videos are addressable
  /// events and the route can fetch them even after replacement.
  String? get replyRootRouteId {
    if (!isVideoReply) return null;
    return replyRootAddressableId ?? replyRootEventId;
  }

  /// The NIP-22 comment this video answers, if it isn't a direct reply
  /// to the root video. A sound can have its own lowercase `e` tag.
  String? get replyParentCommentId {
    if (_firstNostrTagValue('k') != EventKind.comment.toString() ||
        !isVideoReply) {
      return null;
    }

    final root = replyRootEventId;
    bool isParent(String? id) =>
        NostrHexUtils.isValidEventId(id) && id != root && id != audioEventId;

    // audioEventId stores only the first sound. Inspect every reference
    // while its marker is available, before falling back to a snapshot.
    var hasReferences = false;
    for (final tag in nostrEventTags) {
      if (tag.length < 2 || tag.first != 'e') continue;
      hasReferences = true;
      if (videoAudioReferenceFromTags([tag]) != null) continue;
      if (isParent(tag[1])) return tag[1];
    }
    if (hasReferences) return null;
    final cached = rawTags['e'];
    return isParent(cached) ? cached : null;
  }

  /// Total likes combining original Vine likes and live Nostr reactions.
  int get totalLikes => (originalLikes ?? 0) + (nostrLikeCount ?? 0);

  /// The loop count every surface shows: archived Vine loops plus the higher
  /// of Divine's live loops and views, and never less than [loopCountSnapshot].
  ///
  /// The sources lag behind each other, so the highest one wins (#5067).
  int get totalLoops => math.max(
    loopCountSnapshot?.count ?? 0,
    (originalLoops ?? 0) +
        math.max(liveLoops ?? 0, int.tryParse(rawTags['views'] ?? '') ?? 0),
  );

  /// Whether this video carries any loop-count metadata.
  ///
  /// Used by video metadata UI to decide whether to render
  /// `"$totalLoops loops"` or fall back to relative time. Returns true when
  /// any of the loop-related fields is present, even when the
  /// derived [totalLoops] is zero (a deliberate `0` count is still
  /// metadata).
  bool get hasLoopMetadata =>
      originalLoops != null ||
      liveLoops != null ||
      loopCountSnapshot != null ||
      rawTags.containsKey('loops') ||
      rawTags.containsKey('views');

  /// Whether this video carries any archival Vine-era engagement metrics.
  ///
  /// Used by the metadata sheet to decide whether to show the per-source
  /// (Vine vs Divine) engagement breakdown for classic Vines.
  bool get hasOriginalVineMetrics =>
      originalLoops != null ||
      originalLikes != null ||
      originalComments != null ||
      originalReposts != null;

  /// Returns true if this video has an audio reference (Kind 1063).
  bool get hasAudioReference => audioEventId != null;

  /// ProofMode: Get verification level from tags (NIP-145)
  String? get proofModeVerificationLevel {
    final rawLevel = rawTags['verification'];
    if (rawLevel != null && rawLevel.isNotEmpty) return rawLevel;
    if (proofSummary?.isVerified != true) return null;
    final summaryLevel = proofSummary?.level;
    return summaryLevel != null && summaryLevel.isNotEmpty
        ? summaryLevel
        : null;
  }

  /// ProofMode: Get proof manifest from tags (NIP-145)
  String? get proofModeManifest {
    final rawManifest = rawTags['proofmode'];
    if (rawManifest != null && rawManifest.isNotEmpty) return rawManifest;
    return null;
  }

  /// ProofMode: Get device attestation from tags (NIP-145)
  String? get proofModeDeviceAttestation {
    final rawAttestation = rawTags['device_attestation'];
    if (rawAttestation != null && rawAttestation.isNotEmpty) {
      return rawAttestation;
    }
    return null;
  }

  /// ProofMode: Get PGP signature from the embedded `proofmode` manifest.
  ///
  /// Reads `pgpSignature` from the JSON payload of the `proofmode` tag, which
  /// only videos published by earlier app versions carry.
  String? get proofModePgpFingerprint {
    final signature = proofModeManifestJson?['pgpSignature'];
    if (signature is String && signature.isNotEmpty) return signature;
    return null;
  }

  /// ProofMode: Get C2PA Manifest Id
  String? get proofModeC2paManifestId {
    final rawManifestId = rawTags['c2pa_manifest_id'];
    if (rawManifestId != null && rawManifestId.isNotEmpty) {
      return rawManifestId;
    }
    return null;
  }

  /// Parsed `proofmode` tag manifest, or `null` when the tag is missing or
  /// not a JSON object.
  ///
  /// The published manifest may include proof signals without standalone
  /// tags. Older events can also include a PGP signature. New publishers
  /// keep the signature and public key out of this tag.
  Map<String, dynamic>? get proofModeManifestJson {
    final manifest = proofModeManifest;
    if (manifest == null || manifest.isEmpty) return null;
    try {
      final decoded = jsonDecode(manifest);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  /// User-signed creator binding hint emitted alongside ProofMode metadata.
  bool get hasCreatorIdentityBinding {
    return rawTags['identity_binding'] == 'nostr_creator';
  }

  /// Optional verifier that issued a portable CAWG identity overlay.
  String? get identityVerifier {
    return rawTags['identity_verifier'];
  }

  /// Whether this video advertises a portable CAWG identity overlay.
  bool get hasPortableIdentity {
    return rawTags['identity_portable'] == 'cawg';
  }

  /// Field names inside a `proofmode` manifest JSON that represent an actual
  /// proof signal. A manifest that carries none of these (e.g. only a
  /// `videoHash`) is an empty `unverified` shell, not proof.
  static const _proofManifestSignalFields = <String>[
    'pgpSignature',
    'deviceAttestation',
    'c2paManifestId',
    'sensorDataCsv',
  ];

  /// Whether this video has any ProofMode manifest signal, either as a raw tag
  /// or as a compact backend summary.
  ///
  /// The publisher writes a `proofmode` tag unconditionally — even for an
  /// `unverified` upload whose manifest holds only a `videoHash` — so the raw
  /// branch inspects the manifest *content* rather than mere tag presence. A
  /// manifest that parses to JSON without any proof field is not a signal; an
  /// opaque (non-JSON) value is kept as a signal so older or third-party
  /// manifests are not silently dropped.
  bool get hasProofModeManifest {
    return _rawProofModeManifestCarriesProof ||
        proofSummary?.hasUsableProofmode == true;
  }

  bool get _rawProofModeManifestCarriesProof {
    final rawManifest = proofModeManifest;
    if (rawManifest == null) return false;
    final Object? decoded;
    try {
      decoded = jsonDecode(rawManifest);
    } on FormatException {
      return true;
    }
    if (decoded is! Map<String, dynamic>) return false;
    final manifest = decoded;
    return _proofManifestSignalFields.any((field) {
      final value = manifest[field];
      return value is String && value.isNotEmpty;
    });
  }

  /// Whether this video has any device-attestation signal, either as a raw tag
  /// or as a compact backend summary.
  bool get hasProofModeDeviceAttestation {
    return proofModeDeviceAttestation != null ||
        proofSummary?.hasUsableDeviceAttestation == true;
  }

  /// Whether this video has any PGP-signature signal, either as a raw manifest
  /// or as a compact backend summary.
  bool get hasProofModePgpFingerprint {
    return proofModePgpFingerprint != null ||
        proofSummary?.hasUsablePgpSignature == true;
  }

  /// Whether this video has any C2PA-manifest signal, either as a raw tag or
  /// as a compact backend summary.
  bool get hasProofModeC2paManifestId {
    return proofModeC2paManifestId != null ||
        proofSummary?.hasUsableC2paManifest == true;
  }

  bool get hasAddressableDTag =>
      addressableDTag != null && addressableDTag!.isNotEmpty;

  /// The `kind:pubkey:d-tag` coordinate of this video, under its own kind.
  ///
  /// Null without a `d` tag, and for a regular kind (21, 22) even when the
  /// event carries one: those videos have no address. An unknown kind is read
  /// as 34236, Divine's short-video kind.
  String? get addressableId {
    final kind = _coordinateKind;
    if (!hasAddressableDTag || kind == null) return null;
    return AId(kind: kind, pubkey: pubkey, dTag: addressableDTag!).toAString();
  }

  int? get _coordinateKind => switch (eventKind) {
    null => NIP71VideoKinds.addressableShortVideo,
    NIP71VideoKinds.addressableShortVideo ||
    NIP71VideoKinds.addressableNormalVideo => eventKind,
    _ => null,
  };

  /// The kind other events name this video by in their `k` and `K` tags:
  /// its own, or 34236 for a row stored before [eventKind] was kept, when that
  /// was the only kind Divine published.
  int get referenceKind => eventKind ?? NIP71VideoKinds.addressableShortVideo;

  /// The coordinate Divine-only formats name this video by: profile pins,
  /// reply curation and Add yours chains. It is [addressableId], except that
  /// a Kind 34235 video keeps the 34236 key Divine gave it before #10776, so
  /// app versions from before then still read the same events.
  String? get divineAddress {
    final coordinate = addressableId;
    if (coordinate == null) return null;
    return legacyVideoCoordinateFor(coordinate) ?? coordinate;
  }

  /// Canonical identity for feed/session deduplication.
  ///
  /// Addressable short-video events can be republished with a new event id
  /// while still representing the same logical `kind:pubkey:d-tag` video.
  /// Falling back to [id] preserves behavior for non-addressable/legacy rows.
  String get feedDedupKey => (addressableId ?? id).toLowerCase();

  /// ProofMode: Check if video has any proof
  bool get hasProofMode {
    return (proofModeVerificationLevel != null &&
            proofModeVerificationLevel != 'unverified') ||
        hasProofModeManifest ||
        hasProofModePgpFingerprint ||
        hasProofModeDeviceAttestation ||
        hasProofModeC2paManifestId;
  }

  /// Whether trust decisions (the "verified only" preference, the Not Divine
  /// and Human-Made badges) accept this video's proof.
  ///
  /// Only a positive backend verdict grants trust. [hasProofMode] describes
  /// the metadata available for inspection, even before verification.
  bool get hasAcceptedProof => proofSummary?.verdict == ProofVerdict.verified;

  /// ProofMode: Check if video is verified mobile (highest level)
  bool get isVerifiedMobile {
    final rawLevel = rawTags['verification'];
    if (rawLevel != null && rawLevel.isNotEmpty) {
      return rawLevel == 'verified_mobile';
    }
    return proofSummary?.isVerified == true &&
        proofSummary?.level == 'verified_mobile';
  }

  /// ProofMode: Check if video is verified web (medium level)
  bool get isVerifiedWeb {
    final rawLevel = rawTags['verification'];
    if (rawLevel != null && rawLevel.isNotEmpty) {
      return rawLevel == 'verified_web';
    }
    return proofSummary?.isVerified == true &&
        proofSummary?.level == 'verified_web';
  }

  /// ProofMode: Check if video has basic proof (low level)
  bool get hasBasicProof {
    final rawLevel = rawTags['verification'];
    if (rawLevel != null && rawLevel.isNotEmpty) {
      return rawLevel == 'basic_proof';
    }
    return proofSummary?.shouldShowBasicProofTier == true;
  }

  /// Original Vine: Check if this appears to be a recovered original Vine.
  ///
  /// The meaning of `platform` differs by ingestion path, and any publisher
  /// can write the tag, so this is a display signal rather than archive
  /// provenance. Decisions that rely on provenance (trust badges, filters,
  /// credit, audio reuse) read [isVerifiedArchive] or [countsAsArchiveVine]
  /// instead; [isClassicVine] also respects that server decision.
  bool get isOriginalVine {
    return rawTags['platform'] == 'vine';
  }

  /// Whether a Vine-origin video from 2017 or earlier shows the Classic Vine
  /// chip.
  ///
  /// Use the original publish date, or a legacy event date from before Vine
  /// shut down. Respect an explicit server rejection, falling back to the
  /// platform tag only when archive verification is unavailable. This label
  /// does not grant verification or audio reuse.
  bool get isClassicVine {
    return countsAsArchiveVine && isFromVineYears;
  }

  /// Whether the original publish date, or a legacy event date from before
  /// Vine shut down, falls in 2017 or earlier.
  ///
  /// Any publisher can write the date, so on its own it says no more than that
  /// asking the server about the video is worthwhile.
  bool get isFromVineYears {
    final originalPublishedAt =
        int.tryParse(publishedAt ?? '') ??
        int.tryParse(rawTags['published_at'] ?? '') ??
        (createdAt < _vineShutdownAtUtcSeconds ? createdAt : 0);
    return originalPublishedAt > 0 &&
        originalPublishedAt < _classicVineCutoffUtcSeconds;
  }

  /// Whether trust decisions (the "verified only" preference, the Not Divine
  /// and Human-Made badges) treat this video as an archived Vine.
  ///
  /// Funnelcake's verification decides it. Only while Funnelcake could not
  /// check ([isArchiveVerificationUnknown]) does the `platform=vine` tag
  /// stand in, which keeps classics visible through an archive outage and in
  /// lists read without asking Funnelcake ([withArchiveClaim]).
  bool get countsAsArchiveVine =>
      isVerifiedArchive || (isArchiveVerificationUnknown && isOriginalVine);

  /// This video with its own `platform=vine` tag standing in for Funnelcake's
  /// archive check, when its date is from the Vine years too.
  ///
  /// For a read that does not ask Funnelcake, such as a private list's: a
  /// relay copy carries no answer, so the "verified only" preference would
  /// hide every archived Vine. Later videos carry the tag as well, so it does
  /// not count alone. Do not add the copy to a shared cache: a relay copy
  /// merged in later does not clear the mark.
  VideoEvent get withArchiveClaim =>
      !isVerifiedArchive && isOriginalVine && isFromVineYears
      ? copyWith(isArchiveVerificationUnknown: true)
      : this;

  /// All hashtags including the synthetic "classic" tag for original Vines.
  List<String> get allHashtags => [if (isOriginalVine) 'classic', ...hashtags];

  /// True when this is a genuine Vine archive import without a usable original
  /// publish date.
  bool get hasUnknownOriginalDate {
    if (!isOriginalVine) return false;

    final taggedPublishedAt = int.tryParse(rawTags['published_at'] ?? '');
    if (taggedPublishedAt != null && taggedPublishedAt > 0) return false;

    return createdAt <= 0 || createdAt >= _vineShutdownAtUtcSeconds;
  }

  /// Check if this is original content (not a repost)
  bool get isOriginalContent {
    return !isRepost;
  }

  /// Comparator: items with no loop count first (new vines),
  /// then items with loop count sorted by amount desc.
  /// Within groups, break ties by most recent createdAt.
  static int compareByLoopsThenTime(VideoEvent a, VideoEvent b) {
    final aLoops = a.originalLoops;
    final bLoops = b.originalLoops;

    final aHasLoops = aLoops != null && aLoops > 0;
    final bHasLoops = bLoops != null && bLoops > 0;

    if (aHasLoops != bHasLoops) {
      // Items without loop count (or zero loops) should come first
      return aHasLoops ? 1 : -1;
    }

    if (!aHasLoops && !bHasLoops) {
      // Both have no loops: newest first
      return b.createdAt.compareTo(a.createdAt);
    }

    // Both have loops: sort by loops desc, then newest first
    final loopsCompare = bLoops!.compareTo(aLoops!);
    if (loopsCompare != 0) return loopsCompare;
    return b.createdAt.compareTo(a.createdAt);
  }

  /// Enhanced comparator that combines multiple engagement metrics.
  /// Uses embedded metrics from imported vine data. Priority based on
  /// combined engagement: loops + (comments*3) + (likes*2) + (reposts*2.5)
  static int compareByEngagementScore(VideoEvent a, VideoEvent b) {
    // Calculate engagement scores using embedded metrics
    final aScore = _calculateEngagementScore(a);
    final bScore = _calculateEngagementScore(b);

    // Higher score wins
    final scoreCompare = bScore.compareTo(aScore);
    if (scoreCompare != 0) return scoreCompare;

    // If scores are equal, fall back to higher loop count
    final loopCompare = (b.originalLoops ?? 0).compareTo(a.originalLoops ?? 0);
    if (loopCompare != 0) return loopCompare;

    // Final tiebreaker: created_at (though most will have same timestamp
    // from import)
    return b.createdAt.compareTo(a.createdAt);
  }

  /// Calculate weighted engagement score for a video
  /// Uses metrics embedded in the vine import tags
  /// Weights are designed to prioritize meaningful engagement:
  /// - Loops (views): base metric, weight 1.0
  /// - Comments: high engagement, weight 3.0
  /// - Likes: medium engagement, weight 2.0
  /// - Reposts: amplification, weight 2.5
  static double _calculateEngagementScore(VideoEvent event) {
    // Use embedded metrics from imported vine data
    final loops = event.originalLoops ?? 0;
    final comments = event.originalComments ?? 0;
    final likes = event.originalLikes ?? 0;
    final reposts = event.originalReposts ?? 0;

    // Calculate weighted score
    var score = 0.0;
    score += loops * 1.0; // Base weight for views/loops
    score += comments * 3.0; // Comments show high engagement
    score += likes * 2.0; // Likes show appreciation
    score += reposts * 2.5; // Reposts help spread content

    return score;
  }

  static const int _vineShutdownAtUtcSeconds = 1484611200;

  // January 1, 2018 UTC: the Classic Vine display label includes all of 2017.
  static const int _classicVineCutoffUtcSeconds = 1514764800;

  /// Whether [key] names a video URL inside an `imeta` tag.
  ///
  /// Mirrors the `url`-plus-POSTEL'S-LAW-alternates set that
  /// `fromNostrEvent` collects as video URL candidates.
  static bool _isImetaVideoUrlKey(String key) => switch (key) {
    'url' ||
    'hls' ||
    'dash' ||
    'stream' ||
    'streaming' ||
    'fallback' ||
    'mp4' ||
    'video' => true,
    _ => false,
  };

  /// Video URLs advertised in this event's `imeta` tags, deduplicated.
  ///
  /// Uses the same key set ([_isImetaVideoUrlKey]) and
  /// [VideoUrlResolver.isValidVideoUrl] validation as `fromNostrEvent`'s
  /// candidate collection, so imeta URL extraction can't drift from the URL
  /// actually selected into [videoUrl]. Handles both the space-separated
  /// (`"url https://…"`) and positional (`"url", "https://…"`) encodings.
  List<String> get imetaVideoUrls {
    final urls = <String>[];
    for (final tag in nostrEventTags) {
      if (tag.isEmpty || tag.first != 'imeta') continue;
      parseImetaTag(tag, (key, value) {
        final url = value.trim();
        if (_isImetaVideoUrlKey(key) && VideoUrlResolver.isValidVideoUrl(url)) {
          urls.add(url);
        }
      });
    }
    return urls.toSet().toList(growable: false);
  }

  /// Extract width from dimensions string
  int? get width {
    if (dimensions == null) return null;
    final parts = dimensions!.split('x');
    return parts.isNotEmpty ? int.tryParse(parts[0]) : null;
  }

  /// Extract height from dimensions string
  int? get height {
    if (dimensions == null) return null;
    final parts = dimensions!.split('x');
    return parts.length > 1 ? int.tryParse(parts[1]) : null;
  }

  /// Check if video is in portrait orientation
  bool get isPortrait {
    if (width == null || height == null) return false;
    return height! > width!;
  }

  String? _firstNostrTagValue(String tagName) {
    for (final tag in nostrEventTags) {
      if (tag.length < 2 || tag.first != tagName) continue;

      final value = tag[1].trim();
      if (value.isNotEmpty) return value;
    }

    final rawValue = rawTags[tagName]?.trim();
    return rawValue != null && rawValue.isNotEmpty ? rawValue : null;
  }

  int? _kindFromAddressableId(String addressableId) {
    final separatorIndex = addressableId.indexOf(':');
    final kindText = separatorIndex == -1
        ? addressableId
        : addressableId.substring(0, separatorIndex);
    return int.tryParse(kindText);
  }

  /// Get file size in MB
  double? get fileSizeMB {
    if (fileSize == null) return null;
    return fileSize! / (1024 * 1024);
  }

  /// Get formatted duration string (e.g., "0:15")
  String get formattedDuration {
    if (duration == null) return '';
    final minutes = duration! ~/ 60;
    final seconds = duration! % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Get pubkey for display
  String get displayPubkey {
    return pubkey;
  }

  /// Check if this event has video content
  bool get hasVideo => videoUrl?.isNotEmpty ?? false;

  /// Get effective thumbnail URL
  ///
  /// Returns the thumbnailUrl if set, otherwise null. Callers should render a
  /// blurhash or placeholder when this is null.
  String? get effectiveThumbnailUrl {
    if (thumbnailUrl != null && thumbnailUrl!.isNotEmpty) {
      return thumbnailUrl;
    }
    return null;
  }

  /// Check if video URL is a GIF
  bool get isGif {
    if (mimeType != null) {
      return mimeType!.toLowerCase() == 'image/gif';
    }
    if (videoUrl != null) {
      return videoUrl?.toLowerCase().endsWith('.gif') ?? false;
    }
    return false;
  }

  /// Check if video URL is MP4
  bool get isMp4 {
    if (mimeType != null) {
      return mimeType!.toLowerCase() == 'video/mp4';
    }
    if (videoUrl != null) {
      return videoUrl?.toLowerCase().endsWith('.mp4') ?? false;
    }
    return false;
  }

  /// Check if video is WebM format
  bool get isWebM {
    if (mimeType != null && mimeType!.toLowerCase().contains('webm')) {
      return true;
    }
    if (videoUrl != null) {
      return videoUrl?.toLowerCase().endsWith('.webm') ?? false;
    }
    return false;
  }

  /// Create a copy with updated fields
  ///
  /// Use [clearOriginalLoops], [clearOriginalLikes], [clearOriginalComments],
  /// and [clearOriginalReposts] to explicitly set those fields to null.
  /// This is needed because passing null normally keeps the existing value.
  VideoEvent copyWith({
    String? id,
    String? pubkey,
    int? createdAt,
    String? content,
    String? title,
    String? videoUrl,
    String? thumbnailUrl,
    int? duration,
    String? dimensions,
    String? mimeType,
    String? sha256,
    int? fileSize,
    List<String>? hashtags,
    List<String>? categories,
    DateTime? timestamp,
    int? eventCreatedAt,
    String? publishedAt,
    Map<String, String>? rawTags,
    String? vineId,
    String? addressableDTag,
    bool clearAddressableDTag = false,
    String? group,
    String? altText,
    String? blurhash,
    bool? isRepost,
    String? reposterId,
    String? reposterPubkey,
    List<String>? reposterPubkeys,
    DateTime? repostedAt,
    bool? isFlaggedContent,
    String? moderationStatus,
    int? originalLoops,
    int? liveLoops,
    ({int count, DateTime fetchedAt})? loopCountSnapshot,
    int? originalLikes,
    int? originalComments,
    int? originalReposts,
    bool clearOriginalLoops = false,
    bool clearOriginalLikes = false,
    bool clearOriginalComments = false,
    bool clearOriginalReposts = false,
    int? expirationTimestamp,
    String? audioEventId,
    String? audioEventRelay,
    int? nostrLikeCount,
    int? nostrCommentCount,
    int? nostrRepostCount,
    String? authorName,
    String? authorAvatar,
    List<String>? collaboratorPubkeys,
    InspiredByInfo? inspiredByVideo,
    String? inspiredByNpub,
    List<String>? inspiredByPubkeys,
    List<ClipSourceCredit>? clipSourceCredits,
    List<List<String>>? nostrEventTags,
    List<String>? linkUrls,
    List<VideoStickerRegion>? stickerRegions,
    String? textTrackRef,
    List<String>? textTrackRefs,
    String? textTrackContent,
    String? textTrackLang,
    List<String>? contentWarningLabels,
    List<String>? moderationLabels,
    List<String>? warnLabels,
    ProofVerificationSummary? proofSummary,
    bool? isVerifiedArchive,
    bool? isArchiveVerificationUnknown,
    bool? archiveAudioReuseEnabled,
    int? eventKind,
    String? sourceRelay,
    String? seriesCoordinate,
  }) => VideoEvent(
    id: id ?? this.id,
    pubkey: pubkey ?? this.pubkey,
    createdAt: createdAt ?? this.createdAt,
    content: content ?? this.content,
    title: title ?? this.title,
    videoUrl: videoUrl ?? this.videoUrl,
    thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    duration: duration ?? this.duration,
    dimensions: dimensions ?? this.dimensions,
    mimeType: mimeType ?? this.mimeType,
    sha256: sha256 ?? this.sha256,
    fileSize: fileSize ?? this.fileSize,
    hashtags: hashtags ?? this.hashtags,
    categories: categories ?? this.categories,
    homePlacement: homePlacement,
    timestamp: timestamp ?? this.timestamp,
    eventCreatedAt: eventCreatedAt ?? this.eventCreatedAt,
    publishedAt: publishedAt ?? this.publishedAt,
    rawTags: rawTags ?? this.rawTags,
    vineId: vineId ?? this.vineId,
    addressableDTag: clearAddressableDTag
        ? null
        : (addressableDTag ?? this.addressableDTag),
    group: group ?? this.group,
    altText: altText ?? this.altText,
    blurhash: blurhash ?? this.blurhash,
    isRepost: isRepost ?? this.isRepost,
    reposterId: reposterId ?? this.reposterId,
    reposterPubkey: reposterPubkey ?? this.reposterPubkey,
    reposterPubkeys: reposterPubkeys ?? this.reposterPubkeys,
    repostedAt: repostedAt ?? this.repostedAt,
    isFlaggedContent: isFlaggedContent ?? this.isFlaggedContent,
    moderationStatus: moderationStatus ?? this.moderationStatus,
    originalLoops: clearOriginalLoops
        ? null
        : (originalLoops ?? this.originalLoops),
    liveLoops: liveLoops ?? this.liveLoops,
    loopCountSnapshot: loopCountSnapshot ?? this.loopCountSnapshot,
    originalLikes: clearOriginalLikes
        ? null
        : (originalLikes ?? this.originalLikes),
    originalComments: clearOriginalComments
        ? null
        : (originalComments ?? this.originalComments),
    originalReposts: clearOriginalReposts
        ? null
        : (originalReposts ?? this.originalReposts),
    expirationTimestamp: expirationTimestamp ?? this.expirationTimestamp,
    audioEventId: audioEventId ?? this.audioEventId,
    audioEventRelay: audioEventRelay ?? this.audioEventRelay,
    nostrLikeCount: nostrLikeCount ?? this.nostrLikeCount,
    nostrCommentCount: nostrCommentCount ?? this.nostrCommentCount,
    nostrRepostCount: nostrRepostCount ?? this.nostrRepostCount,
    authorName: authorName ?? this.authorName,
    authorAvatar: authorAvatar ?? this.authorAvatar,
    collaboratorPubkeys: collaboratorPubkeys ?? this.collaboratorPubkeys,
    inspiredByVideo: inspiredByVideo ?? this.inspiredByVideo,
    inspiredByNpub: inspiredByNpub ?? this.inspiredByNpub,
    inspiredByPubkeys: inspiredByPubkeys ?? this.inspiredByPubkeys,
    clipSourceCredits: clipSourceCredits ?? this.clipSourceCredits,
    nostrEventTags: nostrEventTags ?? this.nostrEventTags,
    // New tags carry their own links, stickers and series.
    linkUrls: linkUrls ?? (nostrEventTags == null ? this.linkUrls : null),
    stickerRegions:
        stickerRegions ?? (nostrEventTags == null ? this.stickerRegions : null),
    seriesCoordinate:
        seriesCoordinate ??
        (nostrEventTags == null ? this.seriesCoordinate : null),
    textTrackRef: textTrackRef ?? this.textTrackRef,
    textTrackRefs: textTrackRefs ?? this.textTrackRefs,
    textTrackLang: textTrackLang ?? this.textTrackLang,
    textTrackContent: textTrackContent ?? this.textTrackContent,
    contentWarningLabels: contentWarningLabels ?? this.contentWarningLabels,
    moderationLabels: moderationLabels ?? this.moderationLabels,
    warnLabels: warnLabels ?? this.warnLabels,
    proofSummary: proofSummary ?? this.proofSummary,
    isVerifiedArchive: isVerifiedArchive ?? this.isVerifiedArchive,
    isArchiveVerificationUnknown:
        isArchiveVerificationUnknown ?? this.isArchiveVerificationUnknown,
    archiveAudioReuseEnabled:
        archiveAudioReuseEnabled ?? this.archiveAudioReuseEnabled,
    eventKind: eventKind ?? this.eventKind,
    sourceRelay: sourceRelay ?? this.sourceRelay,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VideoEvent && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'VideoEvent('
      'id: $id, '
      'pubkey: $displayPubkey, '
      'title: $title, '
      'duration: $formattedDuration, '
      'createdAt: $createdAt'
      ')';

  // The snapshot drops nostrEventTags. Its single 'e' slot would otherwise
  // keep a later sound reference, which already has its own audioEventId.
  Map<String, String> get _rawTagsForCache {
    if (rawTags['k'] != EventKind.comment.toString() || !isVideoReply) {
      return rawTags;
    }
    final parent = replyParentCommentId;
    if (parent == rawTags['e']) return rawTags;
    // A marker is lost on disk, so never leave a sound in the parent slot.
    if (parent == null) return {...rawTags}..remove('e');
    return {...rawTags, 'e': parent};
  }

  /// Serialize VideoEvent to a JSON-encodable map.
  ///
  /// Explicit allow-list of declared persisted fields. Computed getters,
  /// `hashCode`, and time-dependent values (e.g. `isExpired`) are deliberately
  /// excluded so the output is stable across calls and safe to persist or
  /// transmit. Adding a new persisted field requires updating both this map
  /// and `video_event_to_json_test.dart`.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'pubkey': pubkey,
    'createdAt': createdAt,
    'content': content,
    'title': title,
    'videoUrl': videoUrl,
    'thumbnailUrl': thumbnailUrl,
    'duration': duration,
    'dimensions': dimensions,
    'mimeType': mimeType,
    'sha256': sha256,
    'fileSize': fileSize,
    'hashtags': hashtags,
    'categories': categories,
    'timestamp': timestamp.toIso8601String(),
    'eventCreatedAt': eventCreatedAt,
    'publishedAt': publishedAt,
    'rawTags': _rawTagsForCache,
    'vineId': vineId,
    'addressableDTag': addressableDTag,
    'group': group,
    'altText': altText,
    'blurhash': blurhash,
    'isRepost': isRepost,
    'reposterId': reposterId,
    'reposterPubkey': reposterPubkey,
    'reposterPubkeys': reposterPubkeys,
    'repostedAt': repostedAt?.toIso8601String(),
    'isFlaggedContent': isFlaggedContent,
    'moderationStatus': moderationStatus,
    'originalLoops': originalLoops,
    'liveLoops': liveLoops,
    if (loopCountSnapshot case final snapshot?)
      'loopCountSnapshot': {
        'count': snapshot.count,
        'fetchedAt': snapshot.fetchedAt.toIso8601String(),
      },
    'originalLikes': originalLikes,
    'originalComments': originalComments,
    'originalReposts': originalReposts,
    'expirationTimestamp': expirationTimestamp,
    'audioEventId': audioEventId,
    'audioEventRelay': audioEventRelay,
    'nostrLikeCount': nostrLikeCount,
    'nostrCommentCount': nostrCommentCount,
    'nostrRepostCount': nostrRepostCount,
    'authorName': authorName,
    'authorAvatar': authorAvatar,
    'collaboratorPubkeys': collaboratorPubkeys,
    'linkUrls': linkUrls,
    'stickerRegions': [for (final region in stickerRegions) region.toTag()],
    'inspiredByVideo': inspiredByVideo?.toJson(),
    'inspiredByNpub': inspiredByNpub,
    'inspiredByPubkeys': inspiredByPubkeys,
    'clipSourceCredits': clipSourceCredits
        .map((credit) => credit.toJson())
        .toList(),
    'textTrackRef': textTrackRef,
    'textTrackRefs': textTrackRefs,
    'textTrackContent': textTrackContent,
    'textTrackLang': textTrackLang,
    'contentWarningLabels': contentWarningLabels,
    'moderationLabels': moderationLabels,
    'proofSummary': proofSummary?.toJson(),
    'isVerifiedArchive': isVerifiedArchive,
    'isArchiveVerificationUnknown': isArchiveVerificationUnknown,
    'archiveAudioReuseEnabled': archiveAudioReuseEnabled,
    'eventKind': eventKind,
    'sourceRelay': sourceRelay,
    'seriesCoordinate': seriesCoordinate,
  };

  /// Create a VideoEvent instance representing a repost
  /// Used when displaying Kind 6 repost events in the feed
  /// Supports both single and multiple reposters for consolidation
  static VideoEvent createRepostEvent({
    required VideoEvent originalEvent,
    required String repostEventId,
    required String reposterPubkey,
    required DateTime repostedAt,
    List<String>?
    reposterPubkeys, // Optional: list of all reposters for consolidated reposts
  }) => originalEvent.copyWith(
    isRepost: true,
    reposterId: repostEventId,
    reposterPubkey: reposterPubkey,
    reposterPubkeys:
        reposterPubkeys ?? [reposterPubkey], // Default to single reposter
    repostedAt: repostedAt,
  );
}

/// Exception thrown when parsing video events
class VideoEventException implements Exception {
  const VideoEventException(this.message);
  final String message;

  @override
  String toString() => 'VideoEventException: $message';
}
