// ABOUTME: Provides the signed-in account's record of which series already
// ABOUTME: offered to start from episode 1.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/series_start_nudge_store.dart';

/// The signed-in account's series start nudges, or null while no account is
/// signed in.
final seriesStartNudgesProvider = Provider<SeriesStartNudges?>((ref) {
  final owner = ref.watch(
    nostrSessionProvider.select((session) => session.signedInPubkey),
  );
  if (owner == null) return null;
  final store = SeriesStartNudgeStore(
    ref.watch(sharedPreferencesProvider),
    owner: owner,
  );
  return (wasShown: store.wasShown, markShown: store.markShown);
});
