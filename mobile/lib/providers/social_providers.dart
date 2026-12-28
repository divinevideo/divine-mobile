// ABOUTME: Foundation, DM-retry, and collaborator Riverpod providers split from app_providers.dart
// ABOUTME: Final batch (9c) — pendingAction, outgoingDmRetry, analytics, hashtag, draft, clip,
// ABOUTME: userDataCleanup, contentReporting, contentDeletion, collaborator-3

import 'dart:async';
import 'dart:convert';

import 'package:async/async.dart';
import 'package:collaborator_repository/collaborator_repository.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:meta/meta.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/collab_room/collab_room_service.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/notifications/providers/announcement_providers.dart';
import 'package:openvine/providers/account_deletion_recovery_providers.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/background_activity_provider.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/followed_people_lists_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/notifications_providers.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/personal_event_cache_clear_provider.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/provider_identity_stream.dart';
import 'package:openvine/providers/relay_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sound_library_service_provider.dart';
import 'package:openvine/providers/subtitle_providers.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/services/account_media_cleanup_service.dart';
import 'package:openvine/services/analytics_ingest_client.dart';
import 'package:openvine/services/analytics_service.dart';
import 'package:openvine/services/clip_library_service.dart';
import 'package:openvine/services/collaborator_invite_local_state_adapter.dart';
import 'package:openvine/services/collaborator_invite_state_store.dart';
import 'package:openvine/services/collaborator_response_service.dart';
import 'package:openvine/services/content_deletion_service.dart';
import 'package:openvine/services/content_reporting_service.dart';
import 'package:openvine/services/curated_lists/curated_list_draft_archive.dart';
import 'package:openvine/services/dm_reaction_retry_service.dart';
import 'package:openvine/services/dm_video_store.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/hashtag_service.dart';
import 'package:openvine/services/outgoing_dm_retry_service.dart';
import 'package:openvine/services/pending_action_service.dart';
import 'package:openvine/services/product_event_queue.dart';
import 'package:openvine/services/profile_save_retry_service.dart';
import 'package:openvine/services/report_retry_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/services/view_event_publisher.dart';
import 'package:openvine/services/view_event_retry_service.dart';
import 'package:openvine/utils/local_content_owner.dart';
import 'package:openvine/utils/recap_share_cache.dart';
import 'package:openvine/utils/relay_connected_transitions.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';

part 'social_providers.g.dart';

/// Reconnect trigger for the profile-save and report retry sweeps: emits once
/// each time `connectivity_plus` reports any non-`none` result, so work queued
/// during a brief network drop is re-driven the moment connectivity returns —
/// without waiting for an app-foreground transition. `→ none` transitions are
/// filtered out because a sweep fired on going offline has nothing to do. Both
/// sweeps also check [dmSendConnectivityIsOffline] before attempting (#8389),
/// so the filter only skips a pass that would stop there. The DM reaction
/// sweep wakes on a relay connecting instead (#8516).
Stream<void> _dmRetryConnectivityTriggerStream() => Connectivity()
    .onConnectivityChanged
    .where((results) => results.any((r) => r != ConnectivityResult.none))
    .map<void>((_) {});

typedef PendingUploadOwnerCleanup = Future<int> Function(String ownerPubkey);

final pendingUploadOwnerCleanupProvider = Provider<PendingUploadOwnerCleanup>((
  ref,
) {
  return (ownerPubkey) =>
      ref.read(uploadManagerProvider).deleteAllForOwner(ownerPubkey);
});

final accountUploadsStopProvider = Provider<AccountUploadsStop>((ref) {
  return (ownerPubkey) =>
      ref.read(uploadManagerProvider).stopAllForOwner(ownerPubkey);
});

final accountMediaCleanupServiceProvider = Provider<AccountMediaCleanupService>(
  (ref) {
    final db = ref.watch(databaseProvider);
    return AccountMediaCleanupService(
      draftsDao: db.draftsDao,
      clipsDao: db.clipsDao,
      preferences: ref.watch(sharedPreferencesProvider),
      stopUploads: ref.watch(accountUploadsStopProvider),
    );
  },
);

/// Clears the live watch-history service as well as its device-wide stores.
///
/// The service is initialized before authentication on a cold launch, so
/// clearing Drift and preferences directly would leave the departing
/// account's history in memory until it was persisted again.
final seenVideosClearProvider = Provider<Future<void> Function()>((ref) {
  final db = ref.read(databaseProvider);
  return () {
    if (ref.exists(seenVideosServiceProvider)) {
      return ref.read(seenVideosServiceProvider).clearSeenVideos();
    }
    return db.seenVideosDao.clearAll();
  };
});

/// Resets preference-backed services after an account-boundary sweep.
///
/// These services cache account-specific values in memory, so each must
/// reflect the now-cleared preferences for the rest of the session.
///
/// The five that other providers watch reload in place. Invalidating one
/// while its dependents are paused leaves it for the next widget build to
/// rebuild, and that rebuild refreshes the dependents with a setState during
/// build, which Riverpod 3.3.2 asserts on (#8121). Reloading also covers
/// holders that captured the instance with `ref.read`. A service that was
/// never built reads the cleared preferences when it first is.
///
/// Account and moderation labels are rebuilt at every account boundary
/// anyway because they watch the Nostr client, and only widgets watch audio
/// sharing, so it is still invalidated.
final accountScopedPreferenceServicesResetProvider =
    Provider<Future<void> Function()>((ref) {
      return () async {
        if (ref.exists(divineHostFilterServiceProvider)) {
          ref.read(divineHostFilterServiceProvider).reloadFromStorage();
        }
        if (ref.exists(videoProvenanceFilterServiceProvider)) {
          ref.read(videoProvenanceFilterServiceProvider).reloadFromStorage();
        }
        if (ref.exists(contentFilterServiceProvider)) {
          await ref.read(contentFilterServiceProvider).reloadFromStorage();
        }
        if (ref.exists(languagePreferenceServiceProvider)) {
          await ref.read(languagePreferenceServiceProvider).reloadFromStorage();
        }
        if (ref.exists(subtitleLanguagePreferenceServiceProvider)) {
          await ref
              .read(subtitleLanguagePreferenceServiceProvider)
              .reloadFromStorage();
        }
        if (ref.exists(soundLibraryServiceProvider)) {
          final soundLibrary = await ref.read(
            soundLibraryServiceProvider.future,
          );
          await soundLibrary.reloadCustomSounds();
        }
        ref
          ..invalidate(accountLabelServiceProvider)
          ..invalidate(moderationLabelServiceProvider)
          ..invalidate(audioSharingPreferenceServiceProvider);
      };
    });

/// Stops the live DM gift-wrap subscription during account cleanup.
///
/// The indirection is load-bearing: reading [dmRepositoryProvider] from
/// [userDataCleanupServiceProvider]'s own callback closes the loop
/// userDataCleanup → dmRepository → nostrService → authService →
/// userDataCleanup, which Riverpod's debug cycle guard rejects. See #7389.
final dmListeningStopProvider = Provider<Future<void> Function()>((ref) {
  return () async {
    // Cleanup must not construct a repository just to stop it.
    if (!ref.exists(dmRepositoryProvider)) return;
    await ref.read(dmRepositoryProvider).stopListening();
  };
});

/// Stops only an existing outgoing follower repository before cache deletion.
/// Cleanup must not construct an auth-dependent repository just to stop it.
final myFollowersWritesStopProvider =
    Provider<Future<void> Function(String owner)>((ref) {
      return (owner) async {
        if (!ref.exists(followRepositoryProvider)) return;
        await ref.read(followRepositoryProvider).stopFollowerWrites(owner);
      };
    });

/// Reports whether the device currently has no network connectivity. Wired into
/// `NIP17MessageService` so an offline DM send fails hard (a red "Not delivered"
/// bubble that re-drives on reconnect) instead of being misread as a soft "OK
/// lost" send — the misclassification a stale-`connected` relay socket causes in
/// airplane mode. Mirrors the online predicate in
/// [_dmRetryConnectivityTriggerStream] so the connectivity contract stays in one
/// place. See #6046.
Future<bool> dmSendConnectivityIsOffline() async {
  final results = await Connectivity().checkConnectivity();
  return !results.any((r) => r != ConnectivityResult.none);
}

final collaboratorResponseServiceProvider =
    Provider<CollaboratorResponseService>((ref) {
      return CollaboratorResponseService(
        authService: ref.watch(authServiceProvider),
        nostrClient: ref.watch(nostrServiceProvider),
      );
    });

final collaboratorInviteStateStoreProvider =
    Provider<CollaboratorInviteStateStore>((ref) {
      return CollaboratorInviteStateStore(
        prefs: ref.watch(sharedPreferencesProvider),
      );
    });

final collaboratorInviteRecoveryRepositoryProvider = Provider<DmRepository?>((
  ref,
) {
  final authService = ref.watch(authServiceProvider);
  ref.watch(currentAuthStateProvider);
  final readiness = ref.watch(nostrSessionProvider);

  final userPubkey = authService.currentPublicKeyHex;
  if (userPubkey == null || userPubkey.isEmpty) return null;
  if (!readiness.isReadyForActiveClient || readiness.pubkey != userPubkey) {
    return null;
  }

  return ref.watch(dmRepositoryProvider);
});

final pendingCollaboratorInviteGroupsProvider =
    StreamProvider<List<PendingCollaboratorInviteGroup>>((ref) {
      final repository = ref.watch(
        collaboratorInviteRecoveryRepositoryProvider,
      );
      if (repository == null) {
        return Stream.value(const <PendingCollaboratorInviteGroup>[]);
      }
      return repository.watchPendingCollaboratorInviteGroups();
    });

/// Per-video collaborator confirmation status. Returns `null` until
/// [nostrSessionProvider] has a ready active client, so consumers render a safe
/// fallback instead of capturing a stale Nostr client.
final collaboratorConfirmationRepositoryProvider =
    Provider<CollaboratorConfirmationRepository?>((ref) {
      final authService = ref.watch(authServiceProvider);
      final readiness = ref.watch(nostrSessionProvider);
      final currentUserPubkey = readiness.pubkey;
      final nostrClient = readiness.client;
      if (!readiness.isReadyForActiveClient ||
          currentUserPubkey == null ||
          currentUserPubkey.isEmpty ||
          nostrClient == null ||
          authService.currentIdentity?.pubkey != currentUserPubkey) {
        return null;
      }

      final localStore = ref.watch(collaboratorInviteStateStoreProvider);
      final repo = CollaboratorConfirmationRepository(
        nostrClient: nostrClient,
        localStateReader: CollaboratorInviteLocalStateAdapter(localStore),
        currentUserPubkey: currentUserPubkey,
      );
      ref.onDispose(repo.close);
      return repo;
    });

/// Pending action service for offline sync of social actions
/// Returns null when not authenticated (no userPubkey available)
@Riverpod(keepAlive: true)
PendingActionService? pendingActionService(Ref ref) {
  final connectionStatusService = ref.watch(connectionStatusServiceProvider);
  final authService = ref.watch(authServiceProvider);

  // Watch auth state to rebuild when authentication changes
  ref.watch(currentAuthStateProvider);

  // Need authenticated user for DAO operations
  final userPubkey = authService.currentPublicKeyHex;
  if (userPubkey == null) {
    return null;
  }

  final db = ref.watch(databaseProvider);

  final service = PendingActionService(
    connectionStatusService: connectionStatusService,
    pendingActionsDao: db.pendingActionsDao,
    userPubkey: userPubkey,
  );

  // Initialize asynchronously
  runProviderDetached(
    service.initialize(),
    'initialize pending social actions',
    logName: 'PendingActionService',
  );

  ref.onDispose(service.dispose);
  return service;
}

/// Auto-sweep service for the durable `outgoing_dms` queue.
///
/// Listens to app-foreground transitions and re-publishes the missing
/// self-wrap for any row in `recipient: sent / self: failed` state via
/// [DmRepository.recoverSelfWrap]. Closes the gap left by the
/// SnackBar-only manual retry from PR #4106 — see issue #4124.
///
/// The service is keepAlive but has no UI consumer, so it is read
/// eagerly at app shell startup (`main.dart`) so the foreground
/// subscription is wired up.
///
/// Returns null when the user is not authenticated or when the current Nostr
/// session is not ready — the underlying [DmRepository.recoverSelfWrap]
/// requires `setCredentials` to have run, and gating here is cleaner than
/// catching `StateError` in every sweep pass.
@Riverpod(keepAlive: true)
OutgoingDmRetryService? outgoingDmRetryService(Ref ref) {
  final authService = ref.watch(authServiceProvider);

  // Watch auth state to rebuild on sign-in / sign-out / account switch.
  ref.watch(currentAuthStateProvider);

  final userPubkey = authService.currentPublicKeyHex;
  if (userPubkey == null) return null;

  // Gate on matching Nostr readiness so DmRepository.setCredentials has run by
  // the time the service's first foreground sweep fires.
  final readiness = ref.watch(nostrSessionProvider);
  if (!readiness.isReadyForActiveClient || readiness.pubkey != userPubkey) {
    return null;
  }

  final dmRepository = ref.watch(dmRepositoryProvider);
  final db = ref.watch(databaseProvider);

  // Bridge the synchronous AppForeground notifier into a Stream<bool>
  // so the service's contract stays free of Riverpod types and is easy
  // to drive from unit tests.
  final foregroundController = StreamController<bool>();
  ref.onDispose(foregroundController.close);

  // Re-drive undelivered messages when the network changes, not only on
  // app-foreground transitions — a message queued during a brief network drop
  // would otherwise sit undelivered until the app is backgrounded and
  // re-foregrounded. `offline` runs the service's offline pass, which surfaces
  // unconfirmed pending rows as failed the moment the network drops (#6046).
  // `online` arrives only after the connectivity owner's repair attempt has
  // finished, failed or hit its cap, so the sweep runs after that reconnect
  // instead of racing it, and the pool is not reconnected twice (#8990).
  // A relay connecting also wakes it: a send that reached no relay is not
  // charged, and that is the event it waits for, including a relay server
  // that comes back while the phone stayed online (#8516).
  final nostrClient = ref.watch(nostrServiceProvider);
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);
  final retryTriggerStream = StreamGroup.merge<void>([
    ref.watch(connectivityRelayReconnectProvider).map<void>((_) {}),
    relayConnectedTransitions(
      nostrClient.relayStatusStream,
      initial: nostrClient.relayStatuses,
    ),
    coalesceRetryTriggerBurst(blocklist.stateStream),
  ]);

  final service = OutgoingDmRetryService(
    crashReporting: ref.read(crashReportingServiceProvider),
    dmRepository: dmRepository,
    outgoingDmsDao: db.outgoingDmsDao,
    userPubkey: userPubkey,
    appForegroundStream: foregroundController.stream,
    retryTriggerStream: retryTriggerStream,
    // Same probe the send path uses: an offline sweep pass would burn every
    // row's retry budget on attempts that deterministically fail.
    isOffline: dmSendConnectivityIsOffline,
    environment: ref
        .watch(currentEnvironmentProvider.select((env) => env.environment))
        .name,
  );

  // initialize() subscribes to the controller's stream synchronously
  // (no await before the .listen call), so it is safe to register the
  // ref.listen below afterwards — fireImmediately will reach the
  // service's subscriber.
  runProviderDetached(
    service.initialize(),
    'initialize outgoing DM retries',
    logName: 'OutgoingDmRetryService',
  );

  ref.listen<bool>(appForegroundProvider, (_, next) {
    if (!foregroundController.isClosed) {
      foregroundController.add(next);
    }
  }, fireImmediately: true);

  ref.onDispose(service.dispose);
  return service;
}

/// Auto-sweep service that re-drives the durable pending profile/username save
/// slot (#3161) so a save attempted while relays were unreachable is delivered
/// when connectivity returns. keepAlive with no UI consumer — read eagerly at
/// app shell startup (`main.dart`) so the foreground + connectivity
/// subscriptions are wired.
///
/// Returns null until the user is authenticated and the Nostr session is ready
/// for the active identity (the same readiness [profileRepository] gates on),
/// so drivePendingSave's claim + publish have a live signer and client.
final profileSaveRetryServiceProvider = Provider<ProfileSaveRetryService?>((
  ref,
) {
  final authService = ref.watch(authServiceProvider);

  // Rebuild on sign-in / sign-out / account switch.
  ref.watch(currentAuthStateProvider);

  final userPubkey = authService.currentPublicKeyHex;
  if (userPubkey == null || userPubkey.isEmpty) return null;

  final readiness = ref.watch(nostrSessionProvider);
  if (!readiness.isReadyForActiveClient || readiness.pubkey != userPubkey) {
    return null;
  }

  final profileRepository = ref.watch(profileRepositoryProvider);
  if (profileRepository == null) return null;

  final db = ref.watch(databaseProvider);

  final foregroundController = StreamController<bool>();
  ref.onDispose(foregroundController.close);

  final service = ProfileSaveRetryService(
    crashReporting: ref.read(crashReportingServiceProvider),
    profileRepository: profileRepository,
    pendingProfileSavesDao: db.pendingProfileSavesDao,
    userPubkey: userPubkey,
    appForegroundStream: foregroundController.stream,
    // Shared connectivity trigger: re-drive the moment the network returns,
    // not only on an app-foreground transition.
    retryTriggerStream: _dmRetryConnectivityTriggerStream(),
    isOffline: dmSendConnectivityIsOffline,
  );

  runProviderDetached(
    service.initialize(),
    'initialize profile-save retries',
    logName: 'ProfileSaveRetryService',
  );

  ref.listen<bool>(appForegroundProvider, (_, next) {
    if (!foregroundController.isClosed) {
      foregroundController.add(next);
    }
  }, fireImmediately: true);

  ref.onDispose(service.dispose);
  return service;
});

/// Auto-sweep service that re-drives undelivered DM reactions and removals
/// via [DmReactionsRepository.retry] and [DmReactionsRepository.retryDeletion]
/// on app-foreground transitions, a relay connecting, and an in-session
/// follow-up heartbeat while retryable work remains.
///
/// Gives reactions the durable delivery that DM messages already get from
/// [OutgoingDmRetryService] + the `outgoing_dms` queue: a reaction whose
/// recipient gift wrap failed to land (common on a flaky relay) is otherwise
/// lost with no automatic recovery. keepAlive with no UI consumer, so it is
/// read eagerly at app shell startup (`main.dart`) to wire its triggers.
///
/// Returns null until the user is authenticated and the Nostr session is
/// ready — the same readiness the reaction repository's `setCredentials`
/// needs before a retry can publish.
@Riverpod(keepAlive: true)
DmReactionRetryService? dmReactionRetryService(Ref ref) {
  final authService = ref.watch(authServiceProvider);

  // Watch auth state to rebuild on sign-in / sign-out / account switch.
  ref.watch(currentAuthStateProvider);

  final userPubkey = authService.currentPublicKeyHex;
  if (userPubkey == null) return null;

  // Gate on matching Nostr readiness so the reaction repository's
  // setCredentials has run by the time the first foreground sweep fires.
  final readiness = ref.watch(nostrSessionProvider);
  if (!readiness.isReadyForActiveClient || readiness.pubkey != userPubkey) {
    return null;
  }

  // The retry service can be constructed above the app composition tree.
  // Watching DmRepository makes its downward resolver wiring deterministic
  // before the fire-immediately sweep can settle a retry through the pool.
  ref.watch(dmRepositoryProvider);
  final reactionsRepository = ref.watch(dmReactionsRepositoryProvider);

  // Bridge the synchronous AppForeground notifier into a Stream<bool> so the
  // service's contract stays free of Riverpod types and is easy to drive from
  // unit tests.
  final foregroundController = StreamController<bool>();
  ref.onDispose(foregroundController.close);

  // Re-drive undelivered reactions/removals the moment a relay connects, not
  // only on app-foreground transitions. Unlike the phone's network change this
  // also fires when a relay server comes back while the phone stayed online,
  // and never before a relay can take the send (#8516).
  final nostrClient = ref.watch(nostrServiceProvider);
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);
  final retryTriggerStream = StreamGroup.merge<void>([
    relayConnectedTransitions(
      nostrClient.relayStatusStream,
      initial: nostrClient.relayStatuses,
    ),
    coalesceRetryTriggerBurst(blocklist.stateStream),
  ]);

  final service = DmReactionRetryService(
    crashReporting: ref.read(crashReportingServiceProvider),
    reactionsRepository: reactionsRepository,
    appForegroundStream: foregroundController.stream,
    retryTriggerStream: retryTriggerStream,
    isOffline: dmSendConnectivityIsOffline,
  );

  runProviderDetached(
    service.initialize(),
    'initialize DM reaction retries',
    logName: 'DmReactionRetryService',
  );

  ref.listen<bool>(appForegroundProvider, (_, next) {
    if (!foregroundController.isClosed) {
      foregroundController.add(next);
    }
  }, fireImmediately: true);

  ref.onDispose(service.dispose);
  return service;
}

/// Auto-sweep service for the durable `pending_view_events` queue.
@Riverpod(keepAlive: true)
ViewEventRetryService? viewEventRetryService(Ref ref) {
  final authService = ref.watch(authServiceProvider);

  ref.watch(currentAuthStateProvider);

  final userPubkey = authService.currentPublicKeyHex;
  if (userPubkey == null) return null;

  final readiness = ref.watch(nostrSessionProvider);
  if (!readiness.isReadyForActiveClient || readiness.pubkey != userPubkey) {
    return null;
  }

  final db = ref.watch(databaseProvider);
  final viewPublisher = ref.watch(viewEventPublisherProvider);
  final foregroundController = StreamController<bool>();
  ref.onDispose(foregroundController.close);

  // Consent is not read from `analyticsServiceProvider` here, not even lazily
  // from inside a sweep: that provider watches this one, and Riverpod rejects
  // a `ref.read` back up that edge as a dependency cycle in debug builds.
  // `AnalyticsService` pushes the decision down instead.
  final service = ViewEventRetryService(
    viewEventPublisher: viewPublisher,
    pendingViewEventsDao: db.pendingViewEventsDao,
    userPubkey: userPubkey,
    appForegroundStream: foregroundController.stream,
  );

  runProviderDetached(
    service.initialize(),
    'initialize view-event retries',
    logName: 'ViewEventRetryService',
  );

  ref.listen<bool>(appForegroundProvider, (_, next) {
    if (!foregroundController.isClosed) {
      foregroundController.add(next);
    }
  }, fireImmediately: true);

  ref.onDispose(service.dispose);
  return service;
}

/// Durable queue for first-party product analytics events.
@Riverpod(keepAlive: true)
ProductEventQueue productEventQueue(Ref ref) {
  final db = ref.watch(databaseProvider);
  final env = ref.watch(currentEnvironmentProvider);
  final client = ref.watch(instrumentedHttpClientFactoryProvider)();
  ref.onDispose(client.close);

  final ingestClient = AnalyticsIngestClient(
    httpClient: client,
    nip98AuthService: ref.watch(nip98AuthServiceProvider),
    apiBaseUrl: () => env.apiBaseUrl,
  );
  final queue = ProductEventQueue(
    dao: db.pendingProductEventsDao,
    ingestClient: ingestClient,
    // Read fresh at flush so a logout/login as a different account only
    // publishes that account's own queued events under its own signature.
    currentOwnerPubkey: () => ref.read(authServiceProvider).currentPublicKeyHex,
    // AnalyticsService enables delivery only after it has loaded consent and
    // confirmed this is an explicitly enabled build (the queue defaults to
    // sending disabled).
  );

  ref.listen<bool>(appForegroundProvider, (_, next) {
    if (next) {
      runProviderDetached(
        queue.flush(),
        'flush foreground product events',
        logName: 'ProductEventQueue',
      );
    }
  }, fireImmediately: true);

  return queue;
}

/// Analytics service with opt-out support.
///
/// Publishes Kind 22236 ephemeral Nostr view events via [ViewEventPublisher].
String resolveProductAnalyticsRelease({
  required String runtimeVersion,
  required String environment,
  required String stagingOverride,
}) {
  final isStaging = environment.toUpperCase() == 'STAGING';
  final isSmokeMarker = RegExp(
    r'^staging-smoke-[0-9a-f]{32}$',
  ).hasMatch(stagingOverride);
  return isStaging && isSmokeMarker ? stagingOverride : runtimeVersion;
}

@Riverpod(keepAlive: true) // Keep alive to maintain singleton behavior
AnalyticsService analyticsService(Ref ref) {
  final db = ref.watch(databaseProvider);
  final authService = ref.watch(authServiceProvider);
  final viewPublisher = ref.watch(viewEventPublisherProvider);
  final retryService = ref.watch(viewEventRetryServiceProvider);
  final productQueue = ref.watch(productEventQueueProvider);
  final appVersion = resolveProductAnalyticsRelease(
    runtimeVersion: ref.watch(appVersionProvider),
    environment: const String.fromEnvironment('DEFAULT_ENV'),
    stagingOverride: const String.fromEnvironment('PRODUCT_ANALYTICS_RELEASE'),
  );
  final service = AnalyticsService(
    backgroundActivityManager: ref.read(backgroundActivityManagerProvider),
    viewEventPublisher: viewPublisher,
    pendingViewEventsDao: db.pendingViewEventsDao,
    viewEventRetryService: retryService,
    productEventQueue: productQueue,
    analyticsCollectionControl: ref.watch(analyticsCollectionControlProvider),
    performanceConsentControl: ref.watch(performanceMonitoringServiceProvider),
    currentUserPubkey: () => authService.currentPublicKeyHex,
    appVersion: () => appVersion,
  );

  var lastPubkey = authService.currentPublicKeyHex;
  final unregisterBeforeTeardown = authService
      .registerBeforeSessionTeardownCallback(() async {
        await service.handleIdentityChange();
        lastPubkey = null;
      });
  final authStateSubscription = authService.authStateStream.listen((_) {
    final nextPubkey = authService.currentPublicKeyHex;
    final previousPubkey = lastPubkey;
    lastPubkey = nextPubkey;
    if (previousPubkey != nextPubkey) {
      unawaited(
        service.handleIdentityChange().catchError((Object error) {
          Log.warning(
            'Failed to apply product analytics identity boundary: $error',
            name: 'SocialProviders',
            category: LogCategory.system,
          );
        }),
      );
    }
  });

  // Ensure cleanup on disposal
  ref.onDispose(() {
    unregisterBeforeTeardown();
    unawaited(authStateSubscription.cancel());
    service.dispose();
  });

  // Initialize asynchronously but don't block the provider
  runProviderDetached(
    Future.microtask(service.initialize),
    'initialize product analytics',
    logName: 'AnalyticsService',
  );

  return service;
}

/// Keeps Home's Classics session on the current analytics service.
///
/// [analyticsServiceProvider] rebuilds, and disposes the old service, when the
/// view retry service appears at Nostr-ready for the same account. Home must
/// follow that replacement without rebuilding its feed.
final Provider<Stream<AnalyticsService>>
analyticsServiceIdentityStreamProvider = identityStreamOf<AnalyticsService>(
  analyticsServiceProvider,
);

/// Draft storage service for persisting vine drafts
@riverpod
DraftStorageService draftStorageService(Ref ref) {
  final db = ref.watch(databaseProvider);
  // Rebuild when account changes so ownerPubkey stays current
  ref.watch(currentAuthStateProvider);
  final authService = ref.watch(authServiceProvider);
  final ownerPubkey = resolveLocalContentOwnerPubkey(
    currentPubkeyHex: authService.currentPublicKeyHex,
    preferences: ref.watch(sharedPreferencesProvider),
  );
  return DraftStorageService(
    crashReporter: ref.read(crashReportingServiceProvider),
    draftsDao: db.draftsDao,
    clipsDao: db.clipsDao,
    ownerPubkey: ownerPubkey,
    // Deleting a draft reclaims its audio files; My Sounds can point at one of
    // them, so cleanup has to be able to see the saved sound buckets.
    preferences: ref.watch(sharedPreferencesProvider),
  );
}

/// Clip library service for persisting individual video clips
@riverpod
ClipLibraryService clipLibraryService(Ref ref) {
  final db = ref.watch(databaseProvider);
  // Rebuild when account changes so ownerPubkey stays current
  ref.watch(currentAuthStateProvider);
  final authService = ref.watch(authServiceProvider);
  final ownerPubkey = resolveLocalContentOwnerPubkey(
    currentPubkeyHex: authService.currentPublicKeyHex,
    preferences: ref.watch(sharedPreferencesProvider),
  );
  return ClipLibraryService(
    clipsDao: db.clipsDao,
    draftsDao: db.draftsDao,
    clipCategoriesDao: db.clipCategoriesDao,
    ownerPubkey: ownerPubkey,
  );
}

/// User data cleanup service for handling identity changes
/// Prevents data leakage between different Nostr accounts
@riverpod
UserDataCleanupService userDataCleanupService(Ref ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final db = ref.watch(databaseProvider);
  final accountWrites = ref.watch(accountStateWriteBarrierProvider);
  final peopleListWrites = ref.watch(
    followedPeopleListsWriteCoordinatorProvider,
  );
  final service = UserDataCleanupService(
    prefs,
    listDraftArchive: SecureCuratedListDraftArchive(
      ref.watch(flutterSecureStorageProvider),
    ),
    onAccountStateWritesStop: accountWrites.stop,
    shareRecents: ref.watch(shareRecentsStoreProvider),
  );

  Future<void> clearSharedAccountStores({
    required Future<void> Function(String, Future<void> Function()) required,
    required Future<void> Function(String, Future<void> Function()) safe,
    Future<void> Function()? personalEvents,
  }) async {
    // Issue #3936 requires the NIP-39 identity caches to clear on logout
    // and account switches rather than persisting across identities.
    await safe('identityEvents', db.identityEventsDao.clearAll);
    await safe('identityVerifications', db.identityVerificationsDao.clearAll);
    // The two stores below hold this account's data under a key with no
    // pubkey in it, so the next account reads the previous account's
    // rows. Each already had a clear method; none of them had a caller
    // (#8314).
    //
    // Watch history is feed *dedup* state, so inheriting it also hides
    // videos the incoming account has never seen.
    await required('seenVideos', ref.read(seenVideosClearProvider));
    // Personal events are owner-scoped in Drift, so an account switch
    // only needs to hide them. Delete them when the account itself is
    // being removed; otherwise they remain available after re-auth.
    if (personalEvents != null) {
      await required('personalEvents', personalEvents);
    }
    await required(
      'pushPreferences',
      ref.read(notificationPreferencesStoreProvider).clearPreferences,
    );
    await required(
      'accountScopedPreferenceServices',
      ref.read(accountScopedPreferenceServicesResetProvider),
    );
  }

  // Wire database cleanup callback so signOut() clears DM and notification data.
  // Stop DM listening FIRST to prevent in-flight event handlers from writing
  // to tables that are being cleared (H3 race condition fix).
  // Escaping cleanup reads must go through port providers; direct reads of
  // auth-dependent providers from this callback can recreate #7389.
  //
  // Every delete here is scoped to [userPubkey], the account being left. The
  // DM family used to be wiped unqualified on this path, which destroyed every
  // account's decrypted history on an ordinary switch (#7325).
  //
  // [deleteUserData] additionally widens the destructive paths: it drops rows
  // this account may still need (removal tombstones, retryable reactions) that
  // a plain switch deliberately preserves.
  service.onDatabaseCleanup =
      ({
        String? userPubkey,
        bool deleteUserData = false,
        bool preserveActiveSession = false,
        bool forgetAccount = false,
      }) async {
        if ((deleteUserData || forgetAccount) && userPubkey != null) {
          await accountWrites.stop(userPubkey);
        }

        Future<void> safeCleanup(
          String name,
          Future<void> Function() fn,
        ) async {
          try {
            await fn();
          } catch (e) {
            Log.warning(
              'Failed to clean $name for ${pubkeyForLogs(userPubkey, whenNull: "unknown user")}: $e',
              name: 'UserDataCleanup',
              category: LogCategory.auth,
            );
          }
        }

        Future<void> requiredCleanup(
          String name,
          Future<void> Function() fn,
        ) async {
          try {
            await fn();
          } catch (e) {
            Log.error(
              'Required account-boundary cleanup failed for $name and '
              '${pubkeyForLogs(userPubkey, whenNull: "unknown user")}: $e',
              name: 'UserDataCleanup',
              category: LogCategory.auth,
            );
            rethrow;
          }
        }

        // Every device where an account is signed in can delete its rows, but
        // only the one that asked for the deletion said that the recordings go.
        final request = ref.read(submittedAccountDeletionAttemptProvider);
        final askedHere =
            userPubkey != null && request?.pubkeyHex == userPubkey;
        // The previews go as soon as the account signs out after asking: by the
        // time it is deleted, another account can have its editor open. They go
        // first, because a required step that fails ends the cleanup.
        if (askedHere && !preserveActiveSession) {
          await safeCleanup(
            'transitionPreviews',
            AccountMediaCleanupService.deleteTransitionPreviews,
          );
        }

        if (!preserveActiveSession) {
          await requiredCleanup(
            'dmRepository',
            () => ref.read(dmListeningStopProvider)(),
          );
          try {
            await ref.read(openVineImageCacheClearProvider)();
            ref
                .read(adultMediaAccessRevocationVersionProvider.notifier)
                .increment();
          } catch (e) {
            Log.warning(
              'Failed to clear image cache during user data cleanup: $e',
              name: 'UserDataCleanup',
              category: LogCategory.auth,
            );
          }
        }
        // An active account may still own unattributed legacy rows, so only
        // device-wide teardown clears them.
        // See #7325.
        await requiredCleanup('DM tables', () async {
          await db.transaction(() async {
            if (userPubkey != null) {
              if (preserveActiveSession) {
                await db.directMessagesDao.deleteAllForOwner(userPubkey);
                await db.conversationsDao.deleteAllForOwner(userPubkey);
              } else {
                if (!deleteUserData && !forgetAccount) {
                  await db.conversationsDao.retainMessageIdsForAccountSwitch(
                    userPubkey,
                  );
                }
                // An account that can come back keeps its queued retractions:
                // each row is the only copy of a kind-5 it still has to send,
                // and nothing on the relays can restore it (#9772).
                await db.directMessagesDao.clearForAccountSwitch(
                  userPubkey,
                  keepQueuedRetractions: !deleteUserData && !forgetAccount,
                );
                if (deleteUserData || forgetAccount) {
                  await db.conversationsDao.clearForAccountSwitch(userPubkey);
                } else {
                  // An account that can come back keeps its conversations:
                  // they hold its read state, which re-downloaded messages
                  // cannot restore before the history drain (#10276).
                  await db.conversationsDao.pinReadCursorsToLatestMessage(
                    userPubkey,
                    nowSeconds: DateTime.now().millisecondsSinceEpoch ~/ 1000,
                  );
                  await db.conversationsDao.clearUnowned();
                }
              }
              // Raw failed-decrypt wraps and their terminal dedup ledger must
              // never outlive the decrypted DM data they accompany.
              if (preserveActiveSession) {
                await db.pendingGiftWrapsDao.deleteAllForOwner(userPubkey);
                await db.processedGiftWrapsDao.deleteAllForOwner(userPubkey);
              } else {
                await db.pendingGiftWrapsDao.clearForAccountSwitch(userPubkey);
                await db.processedGiftWrapsDao.clearForAccountSwitch(
                  userPubkey,
                );
              }
            } else {
              await db.directMessagesDao.clearUnowned();
              await db.conversationsDao.clearUnowned();
              await db.pendingGiftWrapsDao.clearUnowned();
              await db.processedGiftWrapsDao.clearUnowned();
            }
          });
        });
        if (deleteUserData && userPubkey != null) {
          await requiredCleanup(
            'conversationDismissals',
            () => db.conversationsDao.clearDismissalsForOwner(userPubkey),
          );
          await requiredCleanup(
            'removedConversations',
            () => db.removedConversationsDao.clearAllForUser(userPubkey),
          );
          await requiredCleanup(
            'removedMessageIds',
            () => db.removedMessageIdsDao.clearAllForUser(userPubkey),
          );
          await requiredCleanup(
            'walletLocalStore',
            () => ref.read(walletAccountCleanupProvider)(userPubkey),
          );
        }
        // Queued kind 22236 views wait for their account's next session to
        // sign them. Once its keys leave the device that session never comes,
        // and a re-import would publish views the user took off the device
        // (#10290). deleteUserData removes them with the other per-user rows.
        // Not required: rows a failed delete leaves are swept once the account
        // is off the known list, while the steps below get no second chance.
        if (forgetAccount && !deleteUserData && userPubkey != null) {
          await safeCleanup(
            'pendingViewEvents',
            () => db.pendingViewEventsDao.deleteAllForUser(userPubkey),
          );
        }
        // Push tickets are kept across a switch, like the conversations they
        // were exchanged in, and go with the account. Not required: the launch
        // sweep deletes whatever a failure leaves once the account is off the
        // known list.
        if ((forgetAccount || deleteUserData) && userPubkey != null) {
          await safeCleanup(
            'dmPushTickets',
            () => db.dmPushTicketsDao.clearAllForUser(userPubkey),
          );
          // Whose profiles the account visited. Same reasoning: kept across a
          // switch, swept at launch if this fails.
          await safeCleanup(
            'profileVisits',
            () => db.profileVisitsDao.deleteAllForOwner(userPubkey),
          );
          await safeCleanup(
            'ownedPeopleLists',
            () => clearOwnedPeopleLists(peopleListWrites, userPubkey),
          );
        }
        // Received video DMs stay on the device across a switch, like the
        // conversations they belong to, and go with the account. Not
        // required: the launch sweep deletes whatever a failure leaves once
        // the account is off the known list.
        if ((forgetAccount || deleteUserData) && userPubkey != null) {
          await safeCleanup(
            'keptDmVideos',
            () => DmVideoStore.deleteOwner(userPubkey),
          );
          // Shared recap exports are decrypted copies of those videos.
          await safeCleanup('recapShareExports', clearRecapShareCache);
          // The decrypted parts of Together rooms, other people's videos
          // included, go with the account too. Unlike the video DMs, no
          // launch sweep follows up: a delete that fails is not retried.
          await safeCleanup(
            'keptCollabRoomParts',
            () => CollabRoomService.deleteOwnerFiles(
              userPubkey,
              storageDirectory: collabRoomStorageDirectory,
            ),
          );
        }
        // Reaction rows keep decrypted rumor payloads (rumor_event_json). Most
        // are re-fetchable DM data and should be wiped with direct_messages,
        // but retryable own rows are also the outgoing queue for unpublished
        // reactions and kind-5 removals. Preserve that subset on a plain
        // account switch, matching outgoing_dms; destructive cleanup wipes all.
        // Owner-scoped rather than clearAll: ownerPubkey is non-nullable here,
        // so unlike direct_messages there are no legacy NULL-owner rows a
        // scoped delete would strand. See #6984.
        if (userPubkey != null) {
          await (deleteUserData ? requiredCleanup : safeCleanup)(
            'dmReactions',
            () => deleteUserData
                ? db.dmReactionsDao.deleteAllForOwner(userPubkey)
                : db.dmReactionsDao.deleteNonRetryableForOwner(userPubkey),
          );
        }
        // Seen IDs have no server-side copy. Owner scoping makes them safe
        // to retain when switching away from an account that can return.
        if (userPubkey != null && (deleteUserData || forgetAccount)) {
          await requiredCleanup(
            'announcements',
            () => ref.read(announcementOwnerCleanupProvider)(userPubkey),
          );
        }
        // Scoped to the leaving account so a switch does not wipe the other
        // account's cached inbox along with this one's.
        await (deleteUserData ? requiredCleanup : safeCleanup)(
          'notifications',
          () => db.notificationsDao.clearAll(ownerPubkey: userPubkey),
        );
        // Owner-scoped, so it also runs when another account stays active and
        // only this one is being deleted from the device.
        if (userPubkey != null) {
          await (deleteUserData ? requiredCleanup : safeCleanup)(
            'myFollowers',
            () async {
              await ref.read(myFollowersWritesStopProvider)(userPubkey);
              await db.myFollowersDao.clearAllForUser(userPubkey);
              await MyFollowersSyncState().clear(userPubkey);
            },
          );
        }
        if (!preserveActiveSession) {
          await clearSharedAccountStores(
            required: requiredCleanup,
            safe: safeCleanup,
            personalEvents: deleteUserData
                ? () => ref.read(personalEventCacheClearProvider)(userPubkey)
                : null,
          );
        }
        // Clear the leaving account's DM sync cursors so its next login
        // re-fetches from relays instead of resuming from a `since:` boundary
        // whose local rows have just been deleted.
        //
        // Per-pubkey, not clearAll: the sweep is prefix-based over every
        // account's keys, so a switch used to drop the *other* accounts'
        // cursors and drain-complete flags too, re-opening a full history
        // re-download for each of them. `clear` has existed for this since it
        // was written — its doc comment already says "Called on account
        // switch" — it just was never wired up. See #7325.
        //
        // main.dart's onDatabaseReset callers keep clearAll: there the whole
        // database was recreated, so every account's cursors are genuinely
        // stale.
        if (userPubkey != null) {
          await (deleteUserData ? requiredCleanup : safeCleanup)(
            'dmSyncState',
            () => DmSyncState(prefs).clear(userPubkey),
          );
        }

        if ((deleteUserData || forgetAccount) && userPubkey != null) {
          await requiredCleanup(
            'challenges',
            () => db.challengeRecordsDao.removeOwner(userPubkey),
          );
          await requiredCleanup(
            'accountSync',
            () => db.accountSyncDao.clearAccount(userPubkey),
          );
        }
        // Per-user data cleanup (#2999): only on destructive paths
        if (deleteUserData && userPubkey != null) {
          Future<void> requiredDelete(
            String name,
            Future<int> Function() fn,
          ) async {
            try {
              await fn();
            } catch (e) {
              Log.error(
                'Failed to clean $name for ${pubkeyForLogs(userPubkey)}: $e',
                name: 'UserDataCleanup',
                category: LogCategory.auth,
              );
              rethrow;
            }
          }

          // Only a request that finished is stored as completed. One that was
          // cancelled on another device is still here when a later one finishes.
          if (askedHere && request?.attempt.status == .completed) {
            // Only the rows deleted below name these files, so a failed lookup
            // stops here for a retry. A file that cannot be deleted does not:
            // the next app start tries it again.
            await requiredCleanup(
              'accountFiles',
              () => ref
                  .read(accountMediaCleanupServiceProvider)
                  .deleteFilesOf(userPubkey),
            );
          }
          await requiredDelete(
            'drafts',
            () => db.draftsDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'clips',
            () => db.clipsDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'clipCategories',
            () => db.clipCategoriesDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'savedCaptionStyles',
            () => db.savedCaptionStylesDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'savedTitleStyles',
            () => db.savedTitleStylesDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'savedEffectStyles',
            () => db.savedEffectStylesDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'pendingUploads',
            () => db.pendingUploadsDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'pendingUploadsHive',
            () => ref.read(pendingUploadOwnerCleanupProvider)(userPubkey),
          );
          await requiredDelete(
            'personalReactions',
            () => db.personalReactionsDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'personalReposts',
            () => db.personalRepostsDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'personalEvents',
            () => db.personalEventsDao.deleteAllForOwner(userPubkey),
          );
          await requiredDelete(
            'pendingActions',
            () => db.pendingActionsDao.clearAll(userPubkey),
          );
          await requiredDelete(
            'outgoingDms',
            () => db.outgoingDmsDao.clearAllForUser(userPubkey),
          );
          // Queued work belonging to the account being removed. These rows
          // carry an owner and are filtered by it at flush, so they never
          // leaked into another account — they were simply never deleted
          // when their owner was (#8314). Scoped by owner, so a still-active
          // account's queue is untouched.
          await requiredDelete(
            'pendingProfileSaves',
            () => db.pendingProfileSavesDao.clear(userPubkey),
          );
          await requiredDelete(
            'pendingViewEvents',
            () => db.pendingViewEventsDao.deleteAllForUser(userPubkey),
          );
          await requiredDelete(
            'pendingProductEvents',
            () => db.pendingProductEventsDao.deleteForOwner(userPubkey),
          );
          // Mirror outgoingDms: a destructive wipe drops the leaving account's
          // undelivered report queue too, so its identity-bearing rows are not
          // orphaned (they only ever sweep under this same pubkey). A plain
          // switch (deleteUserData=false) preserves them, like the DM outbox.
          // #8053.
          await requiredDelete(
            'pendingReports',
            () => db.pendingReportsDao.deleteAllForUser(userPubkey),
          );
          // Each row holds a fully signed future-dated video event. A plain
          // switch keeps them: the relay publishes the held ones regardless,
          // and the rest wait here for the account to sign back in. A
          // removed account's must not outlive it (#3538).
          await requiredDelete(
            'scheduledPosts',
            () => db.scheduledPostsDao.deleteAllForUser(userPubkey),
          );
          // Concord rooms keep the account's signed seals and unsent outbox
          // across every relay and channel scope. A plain switch keeps them,
          // like the DM tables; a removed account's must not outlive it.
          await requiredDelete(
            'concordStore',
            () => db.concordStoreDao.clearAccount(userPubkey),
          );
          await requiredDelete(
            'soundRequests',
            () => db.soundRequestStateDao.clearAccount(userPubkey),
          );
          // Remove only the deleted account's followed-list cache.
          await requiredCleanup(
            'followedPeopleLists',
            () => ref.read(followedPeopleListsClearProvider)(userPubkey),
          );
        }
      };

  // A plain sign-out does not fail when its database cleanup does, so a step
  // that failed before the shared stores must not leave them to the next
  // account (#8587). Each store is tried; the first failure is rethrown.
  service.onSharedStoresCleanup = () async {
    (Object, StackTrace)? firstFailure;
    Future<void> attempt(String name, Future<void> Function() fn) async {
      try {
        await fn();
      } catch (e, stackTrace) {
        Log.error(
          'Shared account store cleanup failed for $name (${e.runtimeType})',
          name: 'UserDataCleanup',
          category: LogCategory.auth,
          stackTrace: stackTrace,
        );
        firstFailure ??= (e, stackTrace);
      }
    }

    await clearSharedAccountStores(required: attempt, safe: attempt);
    if (firstFailure case (final error, final stackTrace)?) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  };

  // Finishes a failed plain sign-out's DM cleanup at a later sign-in. It only
  // touches [owner]'s rows, never a listener, a shared store or a legacy
  // unowned row, so it is safe beside whichever session is live (#8587).
  // The sync cursors go first: rows deleted under a kept cursor would never
  // download again.
  service.onDepartedAccountDmCleanup = (owner) async {
    await DmSyncState(prefs).clear(owner);
    await db.transaction(() async {
      await db.conversationsDao.retainMessageIdsForAccountSwitch(owner);
      // Its queued retractions stay, as on a plain sign-out (#9772).
      await db.directMessagesDao.deleteAllForOwner(
        owner,
        keepQueuedRetractions: true,
      );
      await db.conversationsDao.pinReadCursorsToLatestMessage(
        owner,
        nowSeconds: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
      await db.pendingGiftWrapsDao.deleteAllForOwner(owner);
      await db.processedGiftWrapsDao.deleteAllForOwner(owner);
      // Reaction rows keep decrypted rumor payloads; the retryable own rows
      // are the outgoing queue and stay, as on a plain sign-out.
      await db.dmReactionsDao.deleteNonRetryableForOwner(owner);
    });
  };

  // Wire legacy row claim callback so session setup can attribute
  // pre-multi-account drafts/clips to the current user.
  service.onClaimLegacyRows = (String userPubkey) async {
    await db.draftsDao.claimLegacyRows(
      userPubkey,
      sourceOwnerPubkey: DraftStorageService.anonymousOwnerPubkey,
    );
    await db.clipsDao.claimLegacyRows(
      userPubkey,
      sourceOwnerPubkey: DraftStorageService.anonymousOwnerPubkey,
    );
    await db.clipCategoriesDao.claimLegacyRows(
      userPubkey,
      sourceOwnerPubkey: DraftStorageService.anonymousOwnerPubkey,
    );
    await db.savedCaptionStylesDao.claimLegacyRows(
      userPubkey,
      sourceOwnerPubkey: DraftStorageService.anonymousOwnerPubkey,
    );
    await db.savedTitleStylesDao.claimLegacyRows(
      userPubkey,
      sourceOwnerPubkey: DraftStorageService.anonymousOwnerPubkey,
    );
    await db.savedEffectStylesDao.claimLegacyRows(
      userPubkey,
      sourceOwnerPubkey: DraftStorageService.anonymousOwnerPubkey,
    );
    // Notifications shipped without an owner column, so pre-upgrade rows are
    // unattributed. Claim them for the first account to sign in after the
    // upgrade rather than leaving them visible to every account.
    await db.notificationsDao.claimLegacyRows(userPubkey);
  };

  service
    ..onConversationSweep = db.conversationsDao.deleteForOwnersNotIn
    ..onDirectMessageSweep = db.directMessagesDao.deleteForOwnersNotIn
    ..onQueuedViewSweep = db.pendingViewEventsDao.deleteForUsersNotIn
    ..onKeptDmVideoSweep = DmVideoStore.sweepOwners
    ..onDmPushTicketSweep = db.dmPushTicketsDao.deleteForOwnersNotIn
    ..onProfileVisitSweep = db.profileVisitsDao.deleteForOwnersNotIn
    ..onPeopleListsSweep = sweepOwnedPeopleLists;
  // Kept conversations, retractions and queued views outlive their account
  // when it leaves the known-accounts list without its own cleanup; collect
  // those once per launch as well as after every account cleanup (#10276,
  // #10290, #9772).
  runProviderDetached(
    service.sweepRowsOfUnknownAccounts(),
    'sweep rows of accounts no longer on this device',
    logName: 'UserDataCleanup',
  );
  runProviderDetached(
    DmVideoStore.deleteLegacyPlaybackClips(),
    'remove obsolete decrypted playback clips',
    logName: 'UserDataCleanup',
  );
  runProviderDetached(
    ref.read(gallerySaveServiceProvider).deleteLeftoverCopies(),
    'remove copies a gallery save the app did not finish left behind',
    logName: 'UserDataCleanup',
  );
  runProviderDetached(
    pruneRecapShareCache(),
    'remove expired recap share exports',
    logName: 'UserDataCleanup',
  );

  return service;
}

/// Hashtag service depends on Video event service
@riverpod
HashtagService hashtagService(Ref ref) {
  final videoEventService = ref.watch(videoEventServiceProvider);
  final service = HashtagService(
    videoEventService,
    isForeground: ref.read(appForegroundProvider),
  );
  ref.listen<bool>(appForegroundProvider, (_, foreground) {
    service.setForeground(foreground: foreground);
  });
  ref.onDispose(service.dispose);
  return service;
}

/// Content reporting service for NIP-56 compliance
@riverpod
Future<ContentReportingService> contentReportingService(Ref ref) async {
  final nostrService = ref.watch(nostrServiceProvider);
  final authService = ref.watch(authServiceProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  final env = ref.watch(currentEnvironmentProvider);
  final moderationLabels = ref.watch(moderationLabelServiceProvider);
  final retargetedReports = <String>{};
  final service = ContentReportingService(
    nostrService: nostrService,
    authService: authService,
    prefs: prefs,
    moderationRelayUrl: env.relayUrl,
    // One durable intent for all three destinations, driven by the retry worker.
    pendingReportsDao: ref.watch(databaseProvider).pendingReportsDao,
    // Resolved at filing time (not here) so a NIP-05 refresh or key rotation
    // that lands after this provider builds is still picked up.
    currentModerationPubkey: () => moderationLabels.divineModerationPubkeyHex,
    deliverModerationDm: (report) async {
      if (!ref.mounted ||
          authService.currentPublicKeyHex != report.userPubkey) {
        return false;
      }
      final payload =
          jsonDecode(report.moderationPayload!) as Map<String, dynamic>;
      final repository = ref.read(dmRepositoryProvider);
      if (repository.userPubkey != report.userPubkey) return false;
      final queued = await repository.enqueueSend(
        recipientPubkey: _moderationDmRecipient(
          payload['recipientPubkey'] as String,
          reportId: report.reportId,
          logged: retargetedReports,
        ),
        content: payload['content'] as String,
        additionalTags: (payload['tags'] as List)
            .map((tag) => (tag as List).cast<String>())
            .toList(),
        idempotencyKey: report.reportId,
        createdAt: report.createdAt.millisecondsSinceEpoch ~/ 1000,
      );
      if (!queued.accepted ||
          !ref.mounted ||
          authService.currentPublicKeyHex != report.userPubkey) {
        return false;
      }
      // Recovery sends this DM over NIP-17 only: its report tags keep it out
      // of the legacy kind-4 copy (#8506). The persisted report identity makes
      // a crash between DM enqueue and report bookkeeping safe to replay.
      final result = await repository.recoverFullSend(
        rumorId: queued.queuedRumorId!,
        resetRetryBudget: true,
      );
      return result.success;
    },
  );

  // Initialize the service to enable reporting
  await service.initialize();
  ref.onDispose(service.dispose);

  return service;
}

/// Where a queued report's moderation DM goes (#7851).
///
/// The recipient is stored when the report is filed. If that key has since
/// been retired, the send policy refuses every retry until the DM is dropped,
/// so it goes to this build's pinned key instead, logged once per report.
String _moderationDmRecipient(
  String storedRecipient, {
  required String reportId,
  required Set<String> logged,
}) {
  if (!isRetiredModerationAccount(storedRecipient)) return storedRecipient;
  if (logged.add(reportId)) {
    Log.warning(
      'Report $reportId was queued for the retired moderation key '
      '${pubkeyForLogs(storedRecipient)}; delivering its moderation DM to the '
      'pinned key ${pubkeyForLogs(kModerationPubkeyHex)} instead',
      name: 'ContentReportingService',
      category: LogCategory.system,
    );
  }
  return kModerationPubkeyHex;
}

/// Auto-sweep service for the durable `pending_reports` queue.
///
/// Uses [ContentReportingService] for every delivery attempt after local save.
@Riverpod(keepAlive: true)
Future<ReportRetryService?> reportRetryService(Ref ref) async {
  final authService = ref.watch(authServiceProvider);

  ref.watch(currentAuthStateProvider);

  final userPubkey = authService.currentPublicKeyHex;
  if (userPubkey == null) return null;

  final readiness = ref.watch(nostrSessionProvider);
  if (!readiness.isReadyForActiveClient || readiness.pubkey != userPubkey) {
    return null;
  }

  final db = ref.watch(databaseProvider);
  final driver = await ref.watch(contentReportingServiceProvider.future);
  if (!ref.mounted) return null;
  final foregroundController = StreamController<bool>();
  ref.onDispose(foregroundController.close);

  final service = ReportRetryService(
    driver: driver,
    pendingReportsDao: db.pendingReportsDao,
    userPubkey: userPubkey,
    appForegroundStream: foregroundController.stream,
    retryTriggerStream: _dmRetryConnectivityTriggerStream(),
    isOffline: dmSendConnectivityIsOffline,
    // The worker subscribes to the reporting service rather than the service
    // reading this provider back: this provider watches the service, and
    // Riverpod refuses a read that closes that loop.
    reportQueuedStream: driver.reportQueued,
  );

  unawaited(
    service.initialize().catchError((Object e) {
      Log.error(
        'Failed to initialize ReportRetryService',
        name: 'AppProviders',
        error: e,
      );
    }),
  );

  ref.listen<bool>(appForegroundProvider, (_, next) {
    if (!foregroundController.isClosed) {
      foregroundController.add(next);
    }
  }, fireImmediately: true);

  ref.onDispose(service.dispose);
  return service;
}

/// Content deletion service for NIP-09 delete events
///
/// Kept alive once started, so an account switch can reach the instance a
/// delete is still running on: every caller reads it without listening, and
/// the switch suspends what the leaving container still holds (#8313). A
/// service built before the relay client has started cannot delete, so it is
/// released and the next read builds one that can.
@riverpod
Future<ContentDeletionService> contentDeletionService(Ref ref) async {
  final keepAlive = ref.keepAlive();
  final nostrService = ref.watch(nostrServiceProvider);
  final authService = ref.watch(authServiceProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  final profileStatsDao = ref.watch(databaseProvider).profileStatsDao;
  final service = ContentDeletionService(
    nostrService: nostrService,
    authService: authService,
    prefs: prefs,
    profileStatsDao: profileStatsDao,
  );

  // Initialize the service to enable content deletion
  await service.initialize();
  if (!service.isInitialized) keepAlive.close();

  return service;
}

/// Coalesces rapid bursts on [source] using a leading+trailing window:
/// the first event emits immediately (so single-event unblocks or initial
/// adoption trigger a sweep without delay), and any burst of subsequent events
/// within [window] collapses into a single trailing emission once [window]
/// elapses.
@visibleForTesting
Stream<void> coalesceRetryTriggerBurst(
  Stream<Object?> source, {
  Duration window = const Duration(seconds: 2),
}) {
  late final StreamController<void> controller;
  StreamSubscription<Object?>? subscription;
  Timer? cooldown;
  var pendingTrailing = false;

  void startCooldown() {
    cooldown?.cancel();
    cooldown = Timer(window, () {
      cooldown = null;
      if (pendingTrailing && !controller.isClosed) {
        pendingTrailing = false;
        controller.add(null);
        startCooldown();
      }
    });
  }

  controller = StreamController<void>(
    onListen: () {
      subscription = source.listen(
        (_) {
          if (cooldown == null) {
            controller.add(null);
            startCooldown();
          } else {
            pendingTrailing = true;
          }
        },
        onError: controller.addError,
        onDone: () {
          cooldown?.cancel();
          cooldown = null;
          if (pendingTrailing && !controller.isClosed) {
            pendingTrailing = false;
            controller.add(null);
          }
          unawaited(controller.close());
        },
      );
    },
    onCancel: () {
      cooldown?.cancel();
      cooldown = null;
      return subscription?.cancel();
    },
  );
  return controller.stream;
}
