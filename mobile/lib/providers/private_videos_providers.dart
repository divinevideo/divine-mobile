// ABOUTME: Riverpod wiring for the account's own hidden videos.
// ABOUTME: Null while the feature is off or nobody is signed in.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/services/video_publish/private_post_publisher.dart';

/// The signed-in account's hidden videos, or null when it has no such list.
///
/// Rebuilt on an account switch, so one account never reads another's. Not on
/// a signer change: that can come in the middle of a switch, whose result
/// would be lost. Screens that read the list listen for it and read again.
final privateVideosRepositoryProvider = Provider<PrivateVideosRepository?>((
  ref,
) {
  if (!ref.watch(isFeatureEnabledProvider(FeatureFlag.privateVideos))) {
    return null;
  }
  final ownerPubkey = ref.watch(
    nostrSessionProvider.select((session) => session.signedInPubkey),
  );
  if (ownerPubkey == null || ownerPubkey.isEmpty) return null;
  final repository = PrivateVideosRepository(
    apiClient: ref.watch(funnelcakeApiClientProvider),
    mediaService: ref.watch(blossomUploadServiceProvider),
    nip98AuthService: ref.watch(nip98AuthServiceProvider),
    ownerPubkey: ownerPubkey,
    mediaServerUrl: ref.watch(currentEnvironmentProvider).blossomUrl,
    readPostedVideo: (addressableId) => ref
        .read(videosRepositoryProvider)
        .fetchVideoRevisionFromRelay(
          addressableId,
          relayUrl: ref.read(currentEnvironmentProvider).relayUrl,
        ),
    postVideo: (event) {
      final publisher = ref.read(videoEventPublisherProvider);
      return PrivatePostPublisher(
        authService: ref.read(authServiceProvider),
        readRevision: ref
            .read(videosRepositoryProvider)
            .fetchLatestVideoRevision,
        broadcast: publisher.broadcastScheduledEvent,
        recordPublish: publisher.recordScheduledPublish,
      ).publish(event);
    },
  );
  ref.onDispose(repository.dispose);
  return repository;
});
