// ABOUTME: What NewProfileVideosRepository needs from local watch history.
// ABOUTME: Keeps it independent of the repository that stores the history.

import 'package:db_client/db_client.dart';

/// Which publications the signed-in account watched on this device.
abstract interface class ProfilePlaybackHistory {
  /// Hex pubkey of the watching account, or null when nothing is remembered.
  String? get ownerPubkey;

  /// The first playback of each publication by any of [authors].
  Future<List<AuthorVideoWatch>> playbacks(Iterable<String> authors);

  /// Remembers that [author]'s publication [videoKey] was played.
  Future<void> recordPlayback(String author, String videoKey);

  /// Adds the addresses learned for videos that were played by event ID, keyed
  /// by author and then by that ID.
  Future<void> recordPlaybackAliases(
    Map<String, Map<String, String>> addressesByAuthor,
  );
}
