// ABOUTME: Remembers when the signed-in account last visited other people's
// ABOUTME: profiles. Local only, per account.

import 'package:db_client/db_client.dart';

/// When one account last visited other people's profiles.
///
/// A visit is opening someone's full profile, or watching everything they
/// posted since the visit before it. Opening their profile card is not one.
///
/// Throws whatever the database throws.
class ProfileVisitsRepository {
  /// Creates a repository over [dao] for the account [ownerPubkey], or one
  /// that remembers nothing when nobody is signed in.
  ProfileVisitsRepository({
    required ProfileVisitsDao dao,
    required this.ownerPubkey,
    DateTime Function() now = DateTime.now,
  }) : _dao = dao,
       _now = now;

  final ProfileVisitsDao _dao;
  final DateTime Function() _now;

  /// Hex pubkey of the visiting account, or null when signed out.
  final String? ownerPubkey;

  /// Records a visit to [profilePubkey], now or [at] an earlier moment.
  ///
  /// The latest visit wins, whatever order they are recorded in. The
  /// account's own profile is not recorded.
  Future<void> recordVisit(String profilePubkey, {DateTime? at}) async {
    final owner = ownerPubkey;
    if (owner == null || owner == profilePubkey) return;
    await _dao.recordVisit(
      ownerPubkey: owner,
      profilePubkey: profilePubkey,
      visitedAt: at ?? _now(),
    );
  }

  /// When the account last visited [profilePubkey], or null when it never did
  /// or nobody is signed in.
  Future<DateTime?> lastVisit(String profilePubkey) async {
    final owner = ownerPubkey;
    if (owner == null) return null;
    return _dao.lastVisit(ownerPubkey: owner, profilePubkey: profilePubkey);
  }
}
