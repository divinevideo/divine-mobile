// ABOUTME: Riverpod provider wiring ProfileVisitsRepository to the Drift DAO
// ABOUTME: and the signed-in account.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';
import 'package:openvine/repositories/profile_visits_repository.dart';

/// Provides the [ProfileVisitsRepository] for the signed-in account.
///
/// Rebuilds when the account changes, so a visit is never written for or read
/// from another one.
final profileVisitsRepositoryProvider = Provider<ProfileVisitsRepository>((
  ref,
) {
  return ProfileVisitsRepository(
    database: ref.watch(databaseProvider),
    ownerPubkey: ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    ),
  );
});

/// One cache per signed-in account. Do not initialize the video client until
/// a visible author actually has playback history.
final newProfileVideosRepositoryProvider = Provider<NewProfileVideosRepository>(
  (ref) {
    final history = ref.watch(profileVisitsRepositoryProvider);
    final repository = NewProfileVideosRepository(
      history: history,
      videos: () => ref.read(videosRepositoryProvider),
    );
    final owner = history.ownerPubkey;
    final close = owner == null
        ? repository.close
        : ref
              .read(accountStateWriteBarrierProvider)
              .register(owner, repository.close);
    ref.onDispose(
      () => runProviderDetached(
        close(),
        'close local playback history',
        logName: 'NewProfileVideos',
      ),
    );
    return repository;
  },
);
