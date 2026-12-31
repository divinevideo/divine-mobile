// ABOUTME: Riverpod provider wiring ProfileVisitsRepository to the Drift DAO
// ABOUTME: and the signed-in account.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';
import 'package:openvine/repositories/profile_visits_repository.dart';

/// Provides the [ProfileVisitsRepository] for the signed-in account.
///
/// The ring and profile card personalize from private viewing history. Until
/// this session has a positive clearance, neither record playback nor use it
/// to select authors for remote reads. Losing clearance retires the cache.
final profileVisitsRepositoryProvider = Provider<ProfileVisitsRepository>((
  ref,
) {
  final owner = ref.watch(
    nostrSessionProvider.select((session) => session.signedInPubkey),
  );
  final enabled =
      owner != null && ref.watch(confirmedNotProtectedMinorProvider);
  return ProfileVisitsRepository(
    database: ref.watch(databaseProvider),
    ownerPubkey: enabled ? owner : null,
  );
});

/// One cache per signed-in account. Do not initialize the video client until
/// a visible author actually has playback history.
final newProfileVideosRepositoryProvider = Provider<NewProfileVideosRepository>(
  (ref) {
    final history = ref.watch(profileVisitsRepositoryProvider);
    var listening = false;
    late final NewProfileVideosRepository repository;
    void filtersChanged(int? previous, int next) =>
        repository.invalidateVisibility();
    repository = NewProfileVideosRepository(
      history: history,
      videos: () {
        // Start observing visibility rules with the first video lookup.
        // Initializing them at app startup would start age checks too early.
        if (!listening) {
          listening = true;
          ref.listen(blocklistVersionProvider, filtersChanged);
          ref.listen(contentFilterVersionProvider, filtersChanged);
          ref.listen(divineHostFilterVersionProvider, filtersChanged);
          ref.listen(videoProvenanceFilterVersionProvider, filtersChanged);
          ref.listen(adultContentVerificationVersionProvider, filtersChanged);
          ref.listen(videoDeletionVersionProvider, filtersChanged);
        }
        return ref.read(videosRepositoryProvider).watchVideosByAuthors;
      },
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
