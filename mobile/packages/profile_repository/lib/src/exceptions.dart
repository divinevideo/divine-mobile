import 'package:profile_repository/src/unanswered_profile_relays.dart';

/// Base exception for profile repository operations.
class ProfileRepositoryException implements Exception {
  /// Creates a profile repository exception with an optional [message].
  const ProfileRepositoryException([this.message]);

  /// Optional message describing the exception.
  final String? message;

  @override
  String toString() => 'ProfileRepositoryException: $message';
}

/// Thrown when a profile could not be published to Nostr relays.
class ProfilePublishFailedException extends ProfileRepositoryException {
  /// Creates a profile publish failed exception with an optional [message].
  const ProfilePublishFailedException(super.message);

  @override
  String toString() => 'ProfilePublishFailedException: $message';
}

/// Thrown before publishing when the current profile cannot safely seed a save.
///
/// This remains a [ProfilePublishFailedException] for callers that retry the
/// whole save without distinguishing which phase failed.
class ProfilePublishSeedUnavailableException
    extends ProfilePublishFailedException {
  /// Creates an exception for a save deferred during seed resolution.
  const ProfilePublishSeedUnavailableException(super.message);

  @override
  String toString() => 'ProfilePublishSeedUnavailableException: $message';
}

/// Thrown before publishing when some relays a save needs did not answer, while
/// others did. One of them may hold a newer profile, so nothing is published.
class ProfileRelaysUnansweredException
    extends ProfilePublishSeedUnavailableException {
  /// Creates an exception for a read that [relays] left unfinished.
  const ProfileRelaysUnansweredException(this.relays)
    : super('Not every relay answered. Please try again.');

  /// The relays that did not answer.
  final UnansweredProfileRelays relays;

  @override
  String toString() => 'ProfileRelaysUnansweredException: $message';
}

/// Thrown when a caller cancels a save before publication starts.
class ProfileSaveCancelledException extends ProfileRepositoryException {
  /// Creates a profile save cancellation exception.
  const ProfileSaveCancelledException();
}

/// Thrown when profile publish fails because no relays are connected, or none
/// answered when the current profile was read.
///
/// A sibling of [ProfilePublishFailedException] — both extend
/// [ProfileRepositoryException] directly. This exception signals that the
/// device reaches no Nostr relay rather than a relay actively rejecting the
/// event. The caller can show a connectivity-specific error and
/// offer a reconnect/retry action.
class NoRelaysConnectedException extends ProfileRepositoryException {
  /// Creates a no-relays-connected exception with an optional [message].
  const NoRelaysConnectedException([super.message]);

  @override
  String toString() => 'NoRelaysConnectedException: $message';
}
