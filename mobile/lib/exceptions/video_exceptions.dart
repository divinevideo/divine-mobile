// ABOUTME: Custom exceptions for video-related services
// ABOUTME: Provides specific error types for subscription and network operations

/// Exception thrown when trying to subscribe without relay connections
class ConnectionException implements Exception {
  ConnectionException(this.message);
  final String message;

  @override
  String toString() => 'ConnectionException: $message';
}

/// Exception thrown when attempting duplicate subscriptions
class DuplicateSubscriptionException implements Exception {
  DuplicateSubscriptionException(this.message);
  final String message;

  @override
  String toString() => 'DuplicateSubscriptionException: $message';
}

/// Exception thrown when a video's selected sound is not cleared for reuse.
///
/// Thrown after the media has already uploaded, so it is not an upload or
/// relay failure: only the Nostr event is withheld. It exists as a distinct
/// type so the publish layer can classify it and tell the user the *sound* is
/// the blocker instead of pointing them at their relay settings.
///
/// Raised only for a refusal carried on the sound's own event, where no relay
/// lookup is involved. The legacy source-video resolver cannot produce
/// evidence this strong — its `false` also covers an unreachable relay, a
/// source video outside the query window, and one the viewer's filters
/// dropped — so that path stays an ordinary publish failure.
class AudioReuseNotPermittedException implements Exception {
  AudioReuseNotPermittedException(this.audioEventId);

  /// The selected sound's Nostr event id, or `null` when the sound carries no
  /// referenceable event id.
  final String? audioEventId;

  @override
  String toString() =>
      'AudioReuseNotPermittedException: the selected sound does not grant '
      'reuse consent (audio: $audioEventId)';
}

/// A signer returned a scheduled event stamped with a different
/// `created_at` than the publish time it was asked for (#3538).
///
/// The event is self-consistent — its id hashes its own timestamp — so
/// neither the id check nor the signature check catches it. Publishing it
/// would either be refused by the relay as "not far enough in the future"
/// or, worse, go out now.
class ScheduledSignatureTimestampException implements Exception {
  const ScheduledSignatureTimestampException({
    required this.requestedCreatedAt,
    required this.signedCreatedAt,
  });

  /// The publish time the app asked the signer for, in unix seconds.
  final int requestedCreatedAt;

  /// The timestamp the signer actually stamped, in unix seconds.
  final int signedCreatedAt;

  @override
  String toString() =>
      'ScheduledSignatureTimestampException: signer stamped $signedCreatedAt '
      'instead of $requestedCreatedAt';
}

/// The poll a video's poll, quiz or slider sticker points to could not be
/// signed, or no relay took it, so the video that points to it is held back.
class PollPublishException implements Exception {
  const PollPublishException(this.message);

  /// What went wrong.
  final String message;

  @override
  String toString() => 'PollPublishException: $message';
}

/// A full-length (kind 34235) publish whose active account, or whose signed
/// event, no longer matches the owner and coordinate it was started for.
class VideoPublishIdentityException implements Exception {
  const VideoPublishIdentityException.inactiveOwner()
    : reason = 'The upload owner is no longer the active account.';

  const VideoPublishIdentityException.signedCoordinateMismatch()
    : reason = 'The signed event does not match the requested video.';

  final String reason;

  @override
  String toString() => 'VideoPublishIdentityException: $reason';
}

/// The authoritative Divine publish surface rejected the signed-in account.
class AccountRestrictedPublishException implements Exception {
  const AccountRestrictedPublishException({
    required this.reason,
    required this.source,
  });

  /// The exact authoritative rejection reason, retained for diagnostics.
  final String reason;

  /// Which first-party publish transport supplied [reason].
  final AccountRestrictionSource source;

  @override
  String toString() =>
      'AccountRestrictedPublishException: ${source.name} rejected the account '
      '($reason)';
}

/// First-party source that established an account-level publish restriction.
enum AccountRestrictionSource { rest, webSocket }

/// A sound-sharing replacement could not be signed or accepted by a relay.
class SoundReusePublicationException implements Exception {
  const SoundReusePublicationException(this.message);
  final String message;
  @override
  String toString() => 'SoundReusePublicationException: $message';
}

/// Exception thrown when the new series a post was to go out in was not
/// confirmed as created on this device, or the editor closed while it was
/// being created (#8105).
///
/// The video was not uploaded or published. A relay may still hold the
/// series, when this device could not save it or the relay answered too late.
/// Trying again uses the address kept with the post, so it finds that series
/// instead of creating a second one.
class VideoSeriesNotCreatedException implements Exception {
  const VideoSeriesNotCreatedException([this.reason = .notCreated]);

  /// What stopped the series, which decides what the creator can do about it.
  final VideoSeriesNotCreatedReason reason;

  @override
  String toString() => 'VideoSeriesNotCreatedException(${reason.name})';
}

/// What a [VideoSeriesNotCreatedException] is about.
enum VideoSeriesNotCreatedReason {
  /// The series was not confirmed as created.
  notCreated,

  /// The post could not be saved on this device.
  notSaved,

  /// The post could not be saved because the device has no storage left.
  storageFull,
}

/// Exception thrown when a 60s recording, which goes out as a series, also has
/// a post time (#8105).
///
/// Its episodes go out one after the other right away, so none can wait.
/// Nothing was created, uploaded or published; clearing the post time lets it
/// post.
class VideoSeriesScheduledException implements Exception {
  const VideoSeriesScheduledException();

  @override
  String toString() => 'VideoSeriesScheduledException';
}

/// The edited timeline has an episode below the minimum, before encoding.
class VideoSeriesPartTooShortException implements Exception {
  const VideoSeriesPartTooShortException();
}
