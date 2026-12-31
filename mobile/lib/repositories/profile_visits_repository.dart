// ABOUTME: Remembers which publications the signed-in account watched on
// ABOUTME: this device.

import 'package:db_client/db_client.dart';
import 'package:openvine/repositories/profile_playback_history.dart';

/// Local playback history. Legacy profile visits never count as playback.
///
/// Each event ID and known publication address keeps its first playback for
/// the lifetime of the account on this device, with no time-based expiry.
/// Account removal calls ProfileVisitsDao.deleteAllForOwner. The startup
/// sweep calls ProfileVisitsDao.deleteForOwnersNotIn for removed accounts.
class ProfileVisitsRepository implements ProfilePlaybackHistory {
  /// Creates a repository over [database] for the account [ownerPubkey], or one
  /// that remembers nothing when nobody is signed in.
  ProfileVisitsRepository({
    required AppDatabase database,
    required this.ownerPubkey,
    DateTime Function() now = DateTime.now,
  }) : _database = database,
       _now = now;

  final AppDatabase _database;
  final DateTime Function() _now;

  /// Hex pubkey of the visiting account, or null when signed out.
  @override
  final String? ownerPubkey;

  @override
  Future<void> recordPlayback(String author, String videoKey) async {
    final owner = ownerPubkey;
    if (owner == null || owner == author) return;
    await _database.profileVisitsDao.recordPlayback(
      ownerPubkey: owner,
      authorPubkey: author,
      videoKey: videoKey,
      at: _now(),
    );
  }

  /// Attach addresses learned after playing an ID-only API copy. Read the
  /// original rows for this owner, including any playback during the fetch.
  @override
  Future<void> recordPlaybackAliases(
    Map<String, Map<String, String>> addressesByAuthor,
  ) async {
    final watches = await playbacks(addressesByAuthor.keys);
    for (final watch in watches) {
      final address = addressesByAuthor[watch.authorPubkey]?[watch.videoKey];
      if (address == null) continue;
      await _database.profileVisitsDao.recordPlayback(
        ownerPubkey: watch.ownerPubkey,
        authorPubkey: watch.authorPubkey,
        videoKey: address,
        at: DateTime.fromMillisecondsSinceEpoch(watch.watchedAt),
      );
    }
  }

  @override
  Future<List<AuthorVideoWatch>> playbacks(Iterable<String> authors) async {
    final owner = ownerPubkey;
    if (owner == null) return const [];
    return _database.profileVisitsDao.playbacks(
      owner,
      authors.where((author) => author != owner),
    );
  }
}
