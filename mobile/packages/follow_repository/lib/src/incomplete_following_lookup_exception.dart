/// No contact list was found, but the relays did not show that there is none.
///
/// One of them may hold it without having sent it, or none could be asked, so
/// this does not mean that the account follows nobody.
class IncompleteFollowingLookupException implements Exception {
  /// Creates an [IncompleteFollowingLookupException].
  const IncompleteFollowingLookupException();

  @override
  String toString() =>
      'IncompleteFollowingLookupException: no contact list was found, but '
      'the relays did not show that there is none';
}
