/// A failure to store or synchronize account state.
class AccountStateException implements Exception {
  /// Creates an exception with a [message] for logs.
  const AccountStateException(this.message, {this.retryable = false});

  /// What went wrong, for logs only.
  final String message;

  /// Whether a later attempt can succeed.
  final bool retryable;

  @override
  String toString() => 'AccountStateException: $message';
}
