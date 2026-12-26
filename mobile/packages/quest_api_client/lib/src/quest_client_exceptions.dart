/// The account could not sign the request's NIP-98 authorization, or a
/// different account signed it.
///
/// Nothing was sent. Typically the signer is not ready yet, or the active
/// account changed while the request was being prepared.
class QuestAuthorizationException implements Exception {
  /// Creates the exception.
  const QuestAuthorizationException(this.message);

  /// A developer-facing description.
  final String message;

  @override
  String toString() => 'QuestAuthorizationException: $message';
}

/// The request did not complete: the connection failed or timed out.
class QuestNetworkException implements Exception {
  /// Creates the exception.
  const QuestNetworkException(this.message);

  /// A developer-facing description.
  final String message;

  @override
  String toString() => 'QuestNetworkException: $message';
}

/// The service answered with success, but the body is not a valid progress
/// document.
class QuestInvalidResponseException implements Exception {
  /// Creates the exception.
  const QuestInvalidResponseException(this.message);

  /// A developer-facing description.
  final String message;

  @override
  String toString() => 'QuestInvalidResponseException: $message';
}
