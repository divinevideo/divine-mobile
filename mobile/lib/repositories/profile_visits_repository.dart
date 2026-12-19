// ABOUTME: Remembers which publications the signed-in account watched on
// ABOUTME: this device.

import 'package:db_client/db_client.dart';

/// Local playback history. Legacy profile visits never count as playback.
class ProfileVisitsRepository {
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
  final String? ownerPubkey;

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

  Future<List<AuthorVideoWatch>> playbacks(Iterable<String> authors) async {
    final owner = ownerPubkey;
    if (owner == null) return const [];
    return _database.profileVisitsDao.playbacks(
      owner,
      authors.where((author) => author != owner),
    );
  }
}
