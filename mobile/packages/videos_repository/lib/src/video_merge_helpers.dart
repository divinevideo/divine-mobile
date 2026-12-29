/// Shared merge helpers for profile and Nostr enrichment code paths.
///
/// Keeps engagement parity with Funnelcake when relay/Nostr copies disagree
/// (#3384). Lives in `videos_repository` because both the package's author-feed
/// composition and the app-layer Nostr enrichment utility consume them — the
/// repository is the canonical owner of the merge policy.
library;

import 'dart:math' as math;

import 'package:models/models.dart'
    show NostrHexUtils, ProofVerdict, ProofVerificationSummary, VideoEvent;

/// Merges raw video tags with primary-wins semantics on duplicate keys
/// (`{...secondary, ...primary}`), except `views` and distinct viewers: the
/// higher parsed non-negative count wins (#3384). Distinct viewers are read
/// from `unique_viewers` and `unique_views`, written back only as
/// `unique_viewers`. They are not summed across edits.
///
/// Used by profile relay/REST merge and by Nostr enrichment (#3384).
Map<String, String> mergeVideoRawTagsPrimaryWins(
  Map<String, String> primary,
  Map<String, String> secondary,
) {
  final merged = {...secondary, ...primary};
  final primaryViews = _parseNonNegativeIntTag(primary['views']);
  final secondaryViews = _parseNonNegativeIntTag(secondary['views']);
  if (primaryViews != null || secondaryViews != null) {
    merged['views'] = math
        .max(primaryViews ?? 0, secondaryViews ?? 0)
        .toString();
  }
  final uniqueViewers = _highestUniqueViewers(primary, secondary);
  if (uniqueViewers != null) {
    merged['unique_viewers'] = uniqueViewers.toString();
    merged.remove('unique_views');
  }
  return merged;
}

int? _highestUniqueViewers(
  Map<String, String> primary,
  Map<String, String> secondary,
) {
  int? highest;
  for (final raw in [
    primary['unique_viewers'],
    primary['unique_views'],
    secondary['unique_viewers'],
    secondary['unique_views'],
  ]) {
    final parsed = _parseNonNegativeIntTag(raw);
    if (parsed == null) continue;
    highest = highest == null ? parsed : math.max(highest, parsed);
  }
  return highest;
}

int? _parseNonNegativeIntTag(String? raw) {
  if (raw == null) return null;
  final n = raw.replaceAll(',', '').trim();
  if (n.isEmpty) return null;
  final asInt = int.tryParse(n);
  if (asInt != null) return asInt < 0 ? null : asInt;
  final asDouble = double.tryParse(n);
  if (asDouble == null) return null;
  final rounded = asDouble.round();
  return rounded < 0 ? null : rounded;
}

/// Higher of two nullable counters; null only when both are null (#3384).
int? mergeNullableEngagementMax(int? primary, int? secondary) {
  if (primary == null && secondary == null) return null;
  return math.max(primary ?? 0, secondary ?? 0);
}

/// The backend's answer about [primary]'s proof, from either copy of a video.
///
/// Relay copies carry none, so [secondary]'s fills in, but only for the same
/// event or an unchanged file: the answer describes the media. Of two answers
/// about the same event, the later check wins.
ProofVerificationSummary? mergeProofSummary(
  VideoEvent primary,
  VideoEvent secondary,
) {
  final own = primary.proofSummary;
  final other = secondary.proofSummary;
  if (primary.id != secondary.id) {
    return own ?? (hasSameMedia(primary, secondary) ? other : null);
  }
  return laterProofSummary(own, other);
}

/// The later of two backend answers about the proof of one event.
///
/// A verdict wins over none, however old it is. Where the check times do not
/// tell, a rejection wins over an acceptance, whichever copy was met first.
///
/// So an undated rejection wins over every acceptance and an undated
/// acceptance over no rejection. Of two equal verdicts the harder one to
/// overturn is kept, so the order the copies were met in does not matter.
ProofVerificationSummary? laterProofSummary(
  ProofVerificationSummary? own,
  ProofVerificationSummary? other,
) {
  if (own == null || other == null) return own ?? other;
  if (_isVerdict(own) != _isVerdict(other)) {
    return _isVerdict(own) ? own : other;
  }
  final (ownCheck, otherCheck) = (own.checkedAt, other.checkedAt);
  if (ownCheck != null &&
      otherCheck != null &&
      !ownCheck.isAtSameMomentAs(otherCheck)) {
    return otherCheck.isAfter(ownCheck) ? other : own;
  }
  if (own.verdict != other.verdict) {
    return other.verdict == ProofVerdict.rejected ? other : own;
  }
  return switch (own.verdict) {
    ProofVerdict.rejected when otherCheck == null => other,
    ProofVerdict.verified when ownCheck == null => other,
    _ => own,
  };
}

/// Whether [answer] accepts or rejects the proof.
bool _isVerdict(ProofVerificationSummary answer) =>
    answer.verdict != ProofVerdict.undecided;

/// [primary] with the backend's match in the Vine archive from [secondary],
/// another copy of the same event. Relay copies carry none.
///
/// The backend matches one exact event, so another revision's answer does not
/// count. "Could not check" is not taken over: a later "no" looks like a relay
/// copy, so no merge could clear it again.
VideoEvent mergeArchiveAnswer(VideoEvent primary, VideoEvent secondary) {
  if (primary.id != secondary.id || !secondary.isVerifiedArchive) {
    return primary;
  }
  return primary.copyWith(
    isVerifiedArchive: true,
    isArchiveVerificationUnknown: false,
    archiveAudioReuseEnabled:
        primary.archiveAudioReuseEnabled || secondary.archiveAudioReuseEnabled,
  );
}

/// Whether both events name the same file: by digest, or by URL when [video]
/// is a legacy event without a digest.
bool hasSameMedia(VideoEvent video, VideoEvent other) => video.sha256 != null
    ? video.sha256 == other.sha256
    : video.videoUrl != null && video.videoUrl == other.videoUrl;

/// Whether an [edit] still counts as the Vine that [older] counts as while its
/// archive check could not be made: the file is the same and [older] already
/// carried the `platform` tag itself.
///
/// For deciding whether [edit] takes [older] off the screen. The edit shown or
/// stored must not gain the mark: see [mergeRepublishedVideo].
bool keepsUncheckedArchive(VideoEvent older, VideoEvent edit) =>
    older.isArchiveVerificationUnknown &&
    older.isOriginalVine &&
    hasSameMedia(edit, older);

/// [video] with the viewer's warnings for [revision], another revision of it,
/// added to its own.
///
/// An older revision can stay on screen after an edit in which the creator
/// warns of what the same video shows.
VideoEvent withWarningsOf(VideoEvent video, VideoEvent revision) {
  final warnings = {...video.warnLabels, ...revision.warnLabels};
  return warnings.length == video.warnLabels.length
      ? video
      : video.copyWith(warnLabels: warnings.toList());
}

/// Whether [candidate] wins over [previous] at their shared address per NIP-01.
bool isNewerVideoRevision(VideoEvent candidate, VideoEvent previous) =>
    candidate.nostrCreatedAt > previous.nostrCreatedAt ||
    (candidate.nostrCreatedAt == previous.nostrCreatedAt &&
        candidate.id.compareTo(previous.id) < 0);

/// Fills tags omitted by an indexed copy, keeping its server metadata.
/// Only pass tags learned from the same event ID, never from another edit.
VideoEvent withMissingVideoTags(
  VideoEvent video, {
  String? dTag,
  int? expiration,
}) {
  final addAddress =
      !video.hasAddressableDTag && dTag != null && dTag.isNotEmpty;
  final addExpiration = video.expirationTimestamp == null && expiration != null;
  if (!addAddress && !addExpiration) return video;
  return video.copyWith(
    addressableDTag: addAddress ? dTag : null,
    expirationTimestamp: addExpiration ? expiration : null,
    rawTags: {
      ...video.rawTags,
      if (addAddress) 'd': dTag,
      if (addExpiration) 'expiration': '$expiration',
    },
  );
}

/// The newest of [revisions] that is newer than [video], or null.
VideoEvent? newestRevisionAfter(
  VideoEvent video,
  Iterable<VideoEvent> revisions,
) {
  VideoEvent? newest;
  for (final revision in revisions) {
    if (isNewerVideoRevision(revision, newest ?? video)) newest = revision;
  }
  return newest;
}

/// [republished] as it should replace [existing] in a feed or cache after
/// its owner republished the video (an edit, new subtitles, a sound).
///
/// **Timestamp preservation** — when neither version has a `published_at`
/// tag (common for classic Vine imports), the original `createdAt` /
/// `timestamp` values are kept so the video retains its chronological
/// position in feeds.
///
/// Keep server-derived feed metadata when swapping in the signed revision.
/// Proof and archive status describe the media, so carry them only when its
/// digest (or its URL on legacy events without a digest) is unchanged. The
/// archive's "could not check" is carried within one event only.
VideoEvent mergeRepublishedVideo(VideoEvent existing, VideoEvent republished) {
  final preserveTimestamp =
      existing.publishedAt == null && republished.publishedAt == null;
  final sameMedia = hasSameMedia(republished, existing);
  final captionRef = republished.textTrackRef;
  final captionUrl = Uri.tryParse(captionRef ?? '');
  // An unchanged content-addressed file can still use the indexed fallback.
  // A mutable relay address can hold different captions under the same ref.
  final sameCaptionFile =
      captionRef == existing.textTrackRef &&
      captionUrl != null &&
      captionUrl.hasAuthority &&
      NostrHexUtils.isValidHex32(
        captionUrl.pathSegments.lastOrNull?.split('.').first,
      );
  return republished.copyWith(
    createdAt: preserveTimestamp ? existing.createdAt : null,
    timestamp: preserveTimestamp ? existing.timestamp : null,
    liveLoops: mergeNullableEngagementMax(
      republished.liveLoops,
      existing.liveLoops,
    ),
    nostrLikeCount: republished.nostrLikeCount ?? existing.nostrLikeCount,
    nostrCommentCount:
        republished.nostrCommentCount ?? existing.nostrCommentCount,
    nostrRepostCount: republished.nostrRepostCount ?? existing.nostrRepostCount,
    authorName: republished.authorName ?? existing.authorName,
    authorAvatar: republished.authorAvatar ?? existing.authorAvatar,
    textTrackContent:
        republished.textTrackContent ??
        (sameCaptionFile ? existing.textTrackContent : null),
    rawTags: mergeVideoRawTagsPrimaryWins(republished.rawTags, {
      for (final key in const ['views', 'unique_views', 'unique_viewers'])
        key: ?existing.rawTags[key],
    }),
    categories: republished.categories.isEmpty ? existing.categories : null,
    moderationLabels: {
      ...existing.moderationLabels,
      ...republished.moderationLabels,
    }.toList(),
    proofSummary: sameMedia
        ? republished.proofSummary ?? existing.proofSummary
        : null,
    isVerifiedArchive: sameMedia
        ? republished.isVerifiedArchive || existing.isVerifiedArchive
        : null,
    // "Could not check" counts with the event's own `platform` tag, which an
    // edit can change, so it stays with the event it was said of.
    isArchiveVerificationUnknown: republished.id == existing.id
        ? republished.isArchiveVerificationUnknown ||
              existing.isArchiveVerificationUnknown
        : null,
    archiveAudioReuseEnabled: sameMedia
        ? republished.archiveAudioReuseEnabled ||
              existing.archiveAudioReuseEnabled
        : null,
  );
}
