// ABOUTME: Riverpod provider wiring ProfileVisitsRepository to the Drift DAO
// ABOUTME: and the signed-in account.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/repositories/profile_visits_repository.dart';

/// Provides the [ProfileVisitsRepository] for the signed-in account.
///
/// Rebuilds when the account changes, so a visit is never written for or read
/// from another one.
final profileVisitsRepositoryProvider = Provider<ProfileVisitsRepository>((
  ref,
) {
  return ProfileVisitsRepository(
    dao: ref.watch(databaseProvider).profileVisitsDao,
    ownerPubkey: ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    ),
  );
});
