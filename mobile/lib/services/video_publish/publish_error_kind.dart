// ABOUTME: Stable, localizable classification of video-publish failures.
// ABOUTME: State/persistence carry the kind; the UI maps it to context.l10n.

import 'package:models/models.dart' show VideoStickerKind, VideoStickerRegion;

/// The error a protected minor's post gets for carrying [regions], or `null`
/// when it carries no sticker they cannot post: a question's answers come as
/// private messages, and an RSVP ties them to an event's time and crowd.
PublishErrorKind? protectedAccountStickerError(
  Iterable<VideoStickerRegion> regions,
) => regions
    .map(
      (region) => switch (region.kind) {
        VideoStickerKind.question => PublishErrorKind.questionStickerRestricted,
        VideoStickerKind.rsvp => PublishErrorKind.rsvpStickerRestricted,
        _ => null,
      },
    )
    .nonNulls
    .firstOrNull;

/// Stable categories of video-publish failure.
///
/// A [PublishError] carries one of these instead of an English string, so the
/// UI can localize it via `PublishErrorKindL10n` and a persisted failure can be
/// re-localized in the reader's current locale on interrupted-draft resume.
///
/// The set mirrors the substring branches that previously lived in
/// `VideoPublishService._getUserFriendlyErrorMessage`, plus the direct
/// not-signed-in / no-retry / interrupted / generic cases.
enum PublishErrorKind {
  /// User is not authenticated (also `unauthorized` / 401).
  notSignedIn,

  /// No background upload available to retry.
  noRetry,

  /// No network connectivity (socket / DNS / host-lookup failures).
  noInternet,

  /// Server reachable-by-DNS but the connection was refused/reset/closed.
  serverUnreachable,

  /// The upload exceeded its time budget.
  timeout,

  /// The resumable upload session expired and must be restarted.
  uploadSessionExpired,

  /// TLS / certificate / handshake failure.
  tls,

  /// Media server returned 404 / not found. Carries `serverName`.
  serverNotFound,

  /// Payload too large (413).
  fileTooLarge,

  /// Media server returned 500 / internal error. Carries `serverName`.
  serverInternalError,

  /// Media server temporarily down (502/503). Carries `serverName`.
  serverDown,

  /// Too many uploads in a short window (HTTP 429 / rate limited).
  rateLimited,

  /// Upload forbidden (403).
  forbidden,

  /// A device/app permission was denied (distinct from server [forbidden]).
  permissionDenied,

  /// Local video file missing / path not found.
  fileNotFound,

  /// Not enough device storage.
  lowStorage,

  /// The device ran out of memory during upload (distinct from [lowStorage]
  /// disk space).
  outOfMemory,

  /// Video uploaded but the thumbnail could not be prepared.
  thumbnailFailed,

  /// Media uploaded but the Nostr event could not be published.
  nostrPublishFailed,

  /// The authoritative Divine publish surface rejected the account.
  accountRestricted,

  /// Media uploaded but the selected sound's own event forbids reuse, so the
  /// post was withheld. Distinct from [nostrPublishFailed]: the refusal is
  /// stamped on the event itself, no relay lookup is involved, and retrying
  /// returns the same answer until the user picks a different sound.
  ///
  /// Consent that could not be *verified* — the legacy source-video lookup —
  /// stays [nostrPublishFailed], because that answer cannot tell a refusal
  /// apart from an unreachable relay.
  audioReuseNotPermitted,

  /// The draft is restricted to its creator's device, or can only go to
  /// everyone while private posts are off.
  localOnly,

  /// The account already hides as many videos as it may.
  privateLimitReached,

  /// A previous upload was interrupted (surfaced on resume).
  interrupted,

  /// The relay refused to hold a scheduled post (#3538): wrong kind, too
  /// close or too far in the future, too many pending posts, rate limited or
  /// not entitled. The media is up; the user picks another time or posts now.
  scheduleRejected,

  /// The draft's edit history cannot be read, so the post could not carry
  /// what its stickers show. Opening the draft in the editor rebuilds it.
  overlaysUnavailable,

  /// The draft belongs to a different account than the one signed in now —
  /// the user switched accounts while the upload was in flight. Publishing
  /// would post the video under the wrong identity.
  accountChanged,

  /// The draft carries a question sticker and the account may message only
  /// Divine's own accounts, a protected minor: answers would come as private
  /// messages it cannot receive. Removing the sticker in the editor lets it
  /// post; retrying fails the same way.
  questionStickerRestricted,

  /// The draft carries an RSVP sticker and the account is a protected minor,
  /// kept out of events as it is out of messages. Removing the sticker in
  /// the editor lets it post; retrying fails the same way.
  rsvpStickerRestricted,

  /// The draft's combined title, description, and hashtags exceed the 64 KiB
  /// UTF-8 metadata budget. The user must shorten the metadata before posting.
  metadataLimitReached,

  /// A part of a 60s series went out, but its series does not hold it. A
  /// retry adds it to the series instead of posting it again.
  seriesEpisodeNotAdded,

  /// Unclassified failure — generic "try again" copy.
  generic,
}
