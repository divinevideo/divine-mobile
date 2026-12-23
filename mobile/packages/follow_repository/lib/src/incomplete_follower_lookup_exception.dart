/// Nobody was found, and at least one source answered but not all did.
///
/// The missing answers could still name followers, so this proves neither
/// that nobody follows the account nor that the lookup is down.
class IncompleteFollowerLookupException implements Exception {
  /// Creates an [IncompleteFollowerLookupException].
  const IncompleteFollowerLookupException();

  @override
  String toString() =>
      'IncompleteFollowerLookupException: nobody was found, but not every '
      'follower source answered in full';
}
