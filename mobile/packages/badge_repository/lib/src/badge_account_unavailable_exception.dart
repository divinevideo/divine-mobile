/// Badge work was requested without a signed-in account.
///
/// A kept-alive inbox can refresh after sign-out clears the account key.
/// Refusing that work is an expected lifecycle outcome, not a programming
/// invariant. No account-scoped reads or writes may start without the key.
class BadgeAccountUnavailableException implements Exception {
  /// Creates the failure for badge work without a current account.
  const BadgeAccountUnavailableException();

  @override
  String toString() =>
      'BadgeAccountUnavailableException: Cannot load badges without a current '
      'pubkey';
}
