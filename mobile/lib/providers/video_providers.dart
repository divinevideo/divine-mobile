// ABOUTME: Video & feed Riverpod providers split from app_providers.dart
// ABOUTME: VideoEventService keystone + filters, publishers, repositories, sharing

import 'dart:async';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart' show TableUpdateQuery, UpdateKind;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show Notifier, NotifierProvider, Provider, ProviderListenableSelect;
import 'package:image_picker/image_picker.dart';
import 'package:likes_repository/likes_repository.dart';
import 'package:openvine/blocs/gallery_clip_import/gallery_clip_import_cubit.dart';
import 'package:openvine/config/adaptive_classics.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/current_app_l10n.dart';
import 'package:openvine/models/view_event_drop_reason.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_provenance_providers.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/creator_sync_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/flash_check_provider.dart';
import 'package:openvine/providers/listenable_provider_bridge.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/og_viner_cache_provider.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/provider_identity_stream.dart';
import 'package:openvine/providers/relay_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/saved_sounds_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/short_link_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/thirty_days_quest_providers.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/providers/video_clip_import_provider.dart';
import 'package:openvine/services/app_video_visibility_policy.dart';
import 'package:openvine/services/audio_reuse_consent_resolver.dart';
import 'package:openvine/services/auth_service.dart'
    show AuthService, AuthState;
import 'package:openvine/services/broken_video_tracker.dart';
import 'package:openvine/services/collaborator_invite_service.dart';
import 'package:openvine/services/content_deletion_service.dart';
import 'package:openvine/services/dead_media_feed_guard.dart';
import 'package:openvine/services/dm_audio_fetcher.dart';
import 'package:openvine/services/dm_video_blur_preference_service.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_preview_memory.dart';
import 'package:openvine/services/dm_video_send_cancellation.dart';
import 'package:openvine/services/dm_video_send_service.dart';
import 'package:openvine/services/dm_video_store.dart';
import 'package:openvine/services/event_api_client.dart';
import 'package:openvine/services/event_router.dart';
import 'package:openvine/services/feed_unavailability_gate.dart';
import 'package:openvine/services/mention_resolution_service.dart';
import 'package:openvine/services/native_proofmode_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/published_event_local_echo.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/services/share_recents_store.dart';
import 'package:openvine/services/subscribed_list_video_cache.dart';
import 'package:openvine/services/subscription_manager.dart';
import 'package:openvine/services/video_dm_outbox.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:openvine/services/video_event_resolver.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_filter_builder.dart';
import 'package:openvine/services/video_metadata_update_service.dart';
import 'package:openvine/services/video_moderation_status_service.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_sharing_service.dart';
import 'package:openvine/services/video_thumbnail_service.dart';
import 'package:openvine/services/view_event_publisher.dart';
import 'package:openvine/utils/video_update_stream.dart';
import 'package:quest_repository/quest_repository.dart' show QuestAppAction;
import 'package:reposts_repository/reposts_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'video_providers.g.dart';

const _maxEventRouterQueueDepth = 2000;

/// Video filter builder for constructing relay-aware filters with server-side sorting
@riverpod
VideoFilterBuilder videoFilterBuilder(Ref ref) {
  final capabilityService = ref.watch(relayCapabilityServiceProvider);
  return VideoFilterBuilder(capabilityService);
}

/// Personal event cache service for ALL user's own events
@riverpod
PersonalEventCacheService personalEventCacheService(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final service = PersonalEventCacheService(
    dao: ref.watch(databaseProvider).personalEventsDao,
  );
  ref.onDispose(service.dispose);

  String? initializingPubkey;
  void syncWithAuthState(AuthState authState) {
    if (authState == AuthState.unauthenticated) {
      initializingPubkey = null;
      service.resetCurrentUser();
      return;
    }

    final pubkey = authService.currentPublicKeyHex;
    if (!authService.isAuthenticated || pubkey == null) {
      return;
    }
    if (initializingPubkey == pubkey) {
      return;
    }

    initializingPubkey = pubkey;
    unawaited(
      service
          .initialize(pubkey)
          .catchError((e) {
            Log.warning(
              'Failed to initialize PersonalEventCacheService: $e',
              name: 'PersonalEventCacheService',
            );
          })
          .whenComplete(() {
            if (initializingPubkey == pubkey) {
              initializingPubkey = null;
            }
          }),
    );
  }

  final authSubscription = authService.authStateStream.listen(
    syncWithAuthState,
  );
  ref.onDispose(authSubscription.cancel);
  syncWithAuthState(authService.authState);

  return service;
}

/// Seen videos service for tracking viewed content.
///
/// Split storage: seen set (id+lastSeen) in Drift `seen_videos` table
/// (unbounded, ~1yr TTL) + bounded metrics blob. DB injected when
/// available; tests get the pure-SharedPreferences fallback.
@Riverpod(keepAlive: true)
SeenVideosService seenVideosService(Ref ref) {
  AppDatabase? db;
  try {
    db = ref.watch(databaseProvider);
  } catch (_) {
    db = null;
  }
  final service = SeenVideosService(
    saveDebounceDuration: SeenVideosService.productionSaveDebounceDuration,
    database: db,
    performanceMonitor: ref.watch(performanceMonitoringServiceProvider),
  );
  unawaited(service.initialize());
  ref.onDispose(() => unawaited(service.dispose()));
  return service;
}

/// Subscription manager for centralized subscription management
@Riverpod(keepAlive: true)
SubscriptionManager subscriptionManager(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  return SubscriptionManager(nostrService);
}

/// Video event service: the keystone that owns relay subscriptions and the
/// in-memory video-event set every feed reads from.
///
/// Composes the blocklist, moderation labels, the content/NSFW filter, and
/// the hosting and provenance filters; reattaches [brokenVideoTrackerProvider]
/// through a `ref.listen` rather than capturing one at build time.
///
/// `keepAlive` is load-bearing, not an optimisation: it keeps the service and
/// its relay subscriptions alive while no consumer is listening.
///
/// Tearing the old one down is a separate guard — `ref.onDispose` below.
/// Without it a NostrService client swap (auth cold start, account switch)
/// orphans a service whose periodic timers and auth subscription keep
/// running against the disposed EventRouter (#6174).
@Riverpod(keepAlive: true)
VideoEventService videoEventService(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
  final profileRepository = ref.watch(profileRepositoryProvider);
  final videoFilterBuilder = ref.watch(videoFilterBuilderProvider);
  final db = ref.watch(databaseProvider);
  // Bound the ingestion backlog so a burst of relay events can't grow the
  // queues without limit (a Phase-2 OOM source). 2000 sits well above
  // steady-state depth; tune from the Phase-1 `ingest_queue_depth` telemetry.
  final eventRouter = EventRouter(
    db,
    config: const EventRouterConfig(maxQueueDepth: _maxEventRouterQueueDepth),
  );
  ref.onDispose(eventRouter.dispose);

  final likesRepository = ref.watch(likesRepositoryProvider);
  final moderationLabelService = ref.watch(moderationLabelServiceProvider);
  final divineHostFilterService = ref.watch(divineHostFilterServiceProvider);
  final provenanceFilterService = ref.watch(
    videoProvenanceFilterServiceProvider,
  );
  final feedAspectRatioPreference = ref.watch(
    feedAspectRatioPreferenceServiceProvider,
  );
  final prefs = ref.watch(sharedPreferencesProvider);
  final authService = ref.watch(authServiceProvider);

  final service = VideoEventService(
    nostrService,
    crashReporter: ref.read(crashReportingServiceProvider),
    profileRepository: profileRepository,
    eventRouter: eventRouter,
    videoFilterBuilder: videoFilterBuilder,
    performanceMonitor: ref.watch(performanceMonitoringServiceProvider),
    // Without this the service builds its own ConnectionStatusService, which
    // no bridge can reach, so its offline gate stayed dead even after #8331
    // wired the shared one.
    connectionService: ref.watch(connectionStatusServiceProvider),
  );
  ref.onDispose(service.dispose);
  var persistedDeletions = const <ContentDeletion>[];
  try {
    persistedDeletions = ContentDeletionService.parseDeletionHistory(
      prefs.getString(ContentDeletionService.deletionsStorageKey),
    );
  } on Object catch (error, stackTrace) {
    Log.error(
      'Failed to hydrate video deletion tombstones: $error',
      name: 'VideoEventService',
      category: LogCategory.system,
      error: error,
      stackTrace: stackTrace,
    );
  }
  service.seedKnownDeletionTombstones(
    eventIds: persistedDeletions.map((deletion) => deletion.originalEventId),
    addressableDeletedAt: {
      for (final deletion in persistedDeletions)
        ?deletion.addressableId:
            deletion.deletedAt.millisecondsSinceEpoch ~/ 1000,
    },
  );
  service.setBlocklistRepository(blocklistRepository);
  service.setLikesRepository(likesRepository);
  service.setContentFilterService(ref.watch(contentFilterServiceProvider));
  service.setCurrentUserPubkeyProvider(() => _signedInViewer(ref, authService));
  service.setModerationLabelService(moderationLabelService);
  service.setDivineHostFilterService(divineHostFilterService);
  service.setProvenanceFilterService(provenanceFilterService);
  service.setFeedAspectRatioPreferenceService(feedAspectRatioPreference);

  // Attach the scoped broken-video tracker so videos confirmed unavailable stay
  // filtered out of every list surface across restarts. `fireImmediately`
  // attaches the initial async tracker once it hydrates; later auth transitions
  // rebuild the tracker under a different pubkey scope and reattach it here.
  // See #5237 / #6251.
  ref.listen(brokenVideoTrackerProvider, (_, next) {
    next.whenData(service.setBrokenVideoTracker);
    if (next.hasError) {
      Log.error(
        'Failed to attach broken video tracker to VideoEventService: '
        '${next.error}',
        name: 'VideoEventService',
        category: LogCategory.system,
        error: next.error,
        stackTrace: next.stackTrace,
      );
    }
  }, fireImmediately: true);

  // Teach the OG Viner badge cache from every video that flows through the
  // service. The cache filters internally (only videos funnelcake marks
  // `isVerifiedArchive` contribute pubkeys), so it's safe to feed it every
  // batch: popular, new, classics, profile, hashtag. Search results never pass
  // through filterVideoList, so the search results page teaches the cache.
  final ogVinerCache = ref.read(ogVinerCacheServiceProvider);
  final disposeObserver = service.addVideoObserver(
    (videos) => unawaited(ogVinerCache.learnFromVideos(videos)),
  );
  ref.onDispose(disposeObserver);

  return service;
}

/// Video event publisher for publishing video events to Nostr relays
@Riverpod(keepAlive: true)
VideoEventPublisher videoEventPublisher(Ref ref) {
  final uploadManager = ref.watch(uploadManagerProvider);
  final nostrService = ref.watch(nostrServiceProvider);
  final authService = ref.watch(authServiceProvider);
  final personalEventCache = ref.watch(personalEventCacheServiceProvider);
  final videoEventService = ref.watch(videoEventServiceProvider);
  final blossomUploadService = ref.watch(blossomUploadServiceProvider);
  final profileRepository = ref.watch(profileRepositoryProvider);
  final profileStatsDao = ref.watch(databaseProvider).profileStatsDao;
  final savedSoundsService = ref.watch(savedSoundsServiceProvider);
  final videosRepository = ref.watch(videosRepositoryProvider);
  final consentResolver = AudioReuseConsentResolver(
    videosRepository: videosRepository,
  );

  // REST-first publish: POST the signed event to {eventPublishBaseUrl}/api/events with
  // NIP-98 auth, falling back to the WebSocket relay pool on any failure
  // other than an account restriction. NIP-98 validates the exact URL, so
  // event publish uses the relay HTTP origin rather than production's
  // FunnelCake API host.
  final environmentConfig = ref.watch(currentEnvironmentProvider);
  final nip98AuthService = ref.watch(nip98AuthServiceProvider);
  final eventApiHttpClient = ref.watch(instrumentedHttpClientFactoryProvider)();
  ref.onDispose(eventApiHttpClient.close);
  final eventApiClient = EventApiClient(
    httpClient: eventApiHttpClient,
    nip98AuthService: nip98AuthService,
    apiBaseUrl: () => environmentConfig.eventPublishBaseUrl,
  );

  return VideoEventPublisher(
    uploadManager: uploadManager,
    nostrService: nostrService,
    authService: authService,
    personalEventCache: personalEventCache,
    videoEventService: videoEventService,
    blossomUploadService: blossomUploadService,
    profileRepository: profileRepository,
    profileStatsDao: profileStatsDao,
    savedSoundsService: savedSoundsService,
    // ref.read, not watch: watching soundSyncRepositoryValueProvider here
    // would rebuild this keepAlive provider (and discard its in-flight
    // publish coalescer) every time the vault key resolves. Reading inside
    // the getter instead makes the publisher check the current value at
    // call time without subscribing to it.
    soundSyncRepositoryGetter: () => ref.read(soundSyncRepositoryValueProvider),
    eventApiClient: eventApiClient,
    trustedRelayUrl: environmentConfig.relayUrl,
    audioReuseConsentChecker: consentResolver.verify,
    // ref.read at call time, not watch: this keepAlive provider must not
    // rebuild (and drop its in-flight publish coalescer) when storage is
    // rebuilt, same reasoning as soundSyncRepositoryGetter above.
    publishedEventLocalEcho: PublishedEventLocalEcho(
      (event) => ref.read(videoLocalStorageProvider).saveEventsBatch([event]),
    ),
    // The watch above already rebuilds this provider with the repository, so
    // hand over that instance. Reading `ref` here would throw for a publish
    // still in flight on the instance that rebuild replaced.
    videosRepositoryGetter: () => videosRepository,
    // ref.read at call time, not watch, for the same reason as
    // soundSyncRepositoryGetter: this keepAlive provider must not rebuild.
    rsvpRepositoryGetter: () => ref.read(rsvpRepositoryProvider),
    appVersion: ref.watch(appVersionProvider),
  );
}

/// View event publisher for kind 22236 ephemeral analytics events
///
/// Publishes video view events to track watch time, traffic sources,
/// and enable creator analytics and recommendation systems.
@riverpod
ViewEventPublisher viewEventPublisher(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final authService = ref.watch(authServiceProvider);

  return ViewEventPublisher(
    nostrService: nostrService,
    authService: authService,
    appVersion: ref.watch(appVersionProvider),
    onDrop: (reason, {required String videoId, required String method}) {
      if (!reason.isStructural) return;
      runProviderDetached(
        ref
            .read(crashReportingServiceProvider)
            .recordError(
              Reportable(
                ViewEventInvariantException(reason),
                context: 'ViewEventPublisher.$method',
              ),
              StackTrace.current,
              reason:
                  'ViewEventPublisher.$method.${reason.name}.videoId=$videoId',
            ),
        'report a structural view-event drop',
        logName: 'ViewEventPublisher',
      );
    },
  );
}

/// Subscribed list video cache for merging subscribed list videos into home feed
/// Depends on CuratedListService which is async, so watch the state provider
@Riverpod(keepAlive: true)
SubscribedListVideoCache? subscribedListVideoCache(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final videoEventService = ref.watch(videoEventServiceProvider);

  // Watch the curated lists state to get the service when ready
  final curatedListState = ref.watch(curatedListsStateProvider);

  // Only create cache when CuratedListService is available
  final curatedListService = curatedListState.whenOrNull(
    data: (_) => ref.read(curatedListsStateProvider.notifier).service,
  );

  // Return null if CuratedListService isn't ready yet
  if (curatedListService == null) {
    return null;
  }

  final cache = SubscribedListVideoCache(
    nostrService: nostrService,
    videoEventService: videoEventService,
    curatedListService: curatedListService,
  );

  // Wire up the sync triggers: when lists are subscribed/unsubscribed,
  // sync/remove videos from the cache automatically
  curatedListService.setOnListSubscribed((listId, videoIds) async {
    Log.debug(
      'Syncing subscribed list videos: $listId (${videoIds.length} videos)',
      name: 'SubscribedListVideoCache',
      category: LogCategory.video,
    );
    await cache.syncList(listId, videoIds);
  });

  curatedListService.setOnListUnsubscribed((listId) {
    Log.debug(
      'Removing unsubscribed list from cache: $listId',
      name: 'SubscribedListVideoCache',
      category: LogCategory.video,
    );
    cache.removeList(listId);
  });

  // Sync all subscribed lists on initialization
  runProviderDetached(
    Future.microtask(cache.syncAllSubscribedLists),
    'sync subscribed-list videos',
    logName: 'SubscribedListVideoCache',
  );

  ref.onDispose(() {
    // Clear callbacks when cache is disposed
    curatedListService.setOnListSubscribed(null);
    curatedListService.setOnListUnsubscribed(null);
    cache.dispose();
  });

  return cache;
}

final shareRecentsStoreProvider = Provider<ShareRecentsStore>((ref) {
  return ShareRecentsStore(
    ref.watch(sharedPreferencesProvider),
    loadProfiles: (keys) async =>
        await ref
            .read(profileReadRepositoryProvider)
            ?.getCachedProfiles(pubkeys: keys) ??
        [],
  );
});

final shareRecentsWarmProvider = Provider<void>((ref) {
  final owner = ref.watch(nostrSessionProvider.select((state) => state.pubkey));
  if (owner == null ||
      owner.isEmpty ||
      ref.watch(profileReadRepositoryProvider) == null) {
    return;
  }
  runProviderDetached(
    ref.watch(shareRecentsStoreProvider).warm(owner),
    'warm local share recents',
    logName: 'ShareRecentsStore',
  );
});

/// Video sharing service
///
/// Returns `null` until an identity is known, because it is built from
/// [profileReadRepositoryProvider], which stays null below
/// `NostrSessionPhase.identityKnown` — so a caller during cold start must
/// null-check rather than assume Share is available.
///
/// It takes the read-only profile handle deliberately: gating on the
/// relay-ready client instead made Share a dead tap for that whole window
/// (#6423). The send path gates itself on `canPublishNostrWritesNow`.
///
/// The service sends videos as NIP-17 DMs through the [DmRepository].
@riverpod
VideoSharingService? videoSharingService(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final profileRepository = ref.watch(profileReadRepositoryProvider);
  final dmRepository = ref.watch(dmRepositoryProvider);

  if (profileRepository == null) {
    return null;
  }

  return VideoSharingService(
    authService: authService,
    recentsStore: ref.watch(shareRecentsStoreProvider),
    dmRepository: dmRepository,
    shortLinkClient: ref.watch(shortLinkClientProvider),
  );
}

/// Encrypted video DM send pipeline: encrypt the file, upload the ciphertext
/// to Blossom, then publish the NIP-17 kind 15 metadata.
///
/// A plain [Provider] rather than `@riverpod`: it is a stateless composition
/// of two existing providers and needs no generated override.
final dmVideoSendServiceProvider = Provider<DmVideoSendService>((ref) {
  return DmVideoSendService(
    dmRepository: ref.watch(dmRepositoryProvider),
    blossom: ref.watch(blossomUploadServiceProvider),
  );
});

/// The signed-in account's outgoing video DMs, shared by every screen so a
/// send keeps running when its conversation is closed.
///
/// Keyed on the account alone: the send service, clip verifier and clip
/// importer are read when a send runs, so a rebuild of the DM repository does
/// not drop queued or in-flight sends. Rebuilt, and the old one disposed, when
/// the account changes.
///
/// The rebuild is scheduled, not immediate, so a job queued by the outgoing
/// account can start in the frame before it lands — the same provider lag
/// [currentAccountIdProvider] documents for saved-sound imports. Each send
/// therefore re-checks the account before it starts and refuses on a mismatch,
/// instead of handing the outgoing account's video to the incoming account's
/// send service.
final videoDmOutboxProvider = Provider<VideoDmOutbox>((ref) {
  final accountId = ref.watch(currentAccountIdProvider);
  final readinessChanges = StreamController<NostrSessionReadiness>.broadcast(
    sync: true,
  );
  bool ownsSession() =>
      accountId != null && ref.read(currentAccountIdProvider) == accountId;
  Future<void> waitUntilReady(DmVideoSendCancellation attempt) async {
    final ready = Completer<void>();
    void check(NostrSessionReadiness session) {
      if (!ownsSession() ||
          session.phase == NostrSessionPhase.signedOut ||
          session.phase == NostrSessionPhase.tearingDown ||
          session.pubkey != accountId) {
        attempt.cancel('originating session ended');
      } else if (session.isReadyForActiveClient && !ready.isCompleted) {
        ready.complete();
      }
    }

    final subscription = readinessChanges.stream.listen(check);
    try {
      check(ref.read(nostrSessionProvider));
      await attempt.waitFor(ready.future);
    } finally {
      await subscription.cancel();
    }
  }

  final outbox = VideoDmOutbox(
    sendService: () => ref.read(dmVideoSendServiceProvider),
    isAccountCurrent: ownsSession,
    onGroupVideoSent: () => ref.read(reportQuestActionProvider)(
      QuestAppAction.videoSharedToGroup,
    ),
    keepSentPreview: (messageId, frame) async {
      if (!ownsSession()) return null;
      return ref.read(dmVideoStoreProvider)?.keepSentPreview(messageId, frame);
    },
    waitUntilReady: waitUntilReady,
    clipVerifier: () => ref.read(clipProvenanceVerifierProvider),
    signOwnRecordings: NativeProofModeService.signOwnRecordings,
    isArchivedVine: (path) async =>
        await ref
            .read(videoClipImportServiceProvider)
            .findArchivedVine(
              File(path),
            ) !=
        null,
  );
  ref.listen<NostrSessionReadiness>(nostrSessionProvider, (_, session) {
    readinessChanges.add(session);
    if (session.phase == NostrSessionPhase.signedOut ||
        session.phase == NostrSessionPhase.tearingDown ||
        session.pubkey != accountId) {
      outbox.cancelPendingSends();
    }
  });
  ref.onDispose(() {
    outbox.dispose();
    unawaited(readinessChanges.close());
  });
  return outbox;
});

/// Downloads and decrypts received encrypted video DMs.
///
/// Stateless apart from its HTTP client, so it outlives account switches.
final dmVideoDecryptorProvider = Provider<DmVideoDecryptor>(
  (ref) => DmVideoDecryptor(),
);

/// The signed-in account's received video DMs, kept on this device, or null
/// when no account is signed in, or on the web, which has no folder for them.
///
/// Rebuilt when the account changes, so each account reads only its own
/// folder. Prunes old and excess videos once when built, and again at
/// sign-out before the account's DM rows are cleared: a retraction shows
/// only in those rows.
final dmVideoStoreProvider = Provider<DmVideoStore?>((ref) {
  // The web target has neither filesystem storage nor path_provider support.
  if (kIsWeb) return null;
  final owner = ref.watch(currentAccountIdProvider);
  if (owner == null || owner.isEmpty) return null;
  final db = ref.watch(databaseProvider);
  final decryptor = ref.watch(dmVideoDecryptorProvider);
  final store = DmVideoStore(
    ownerPubkey: owner,
    fetchVideo: decryptor.decrypt,
    fetchAudio: dmAudioFetcherFor(decryptor),
    isMessageGone: dmVideoMessageGone(db, owner),
    isConversationRemoved: dmVideoConversationRemoved(db, owner),
    findMessageLocation: (messageId) async {
      final row = await db.directMessagesDao.getMessageById(
        messageId,
        ownerPubkey: owner,
      );
      return row == null
          ? null
          : (conversationId: row.conversationId, sentAt: row.createdAt);
    },
    crashReporter: ref.read(crashReportingServiceProvider),
  );
  final goneCleanup = pruneWhenDmVideoMessagesGo(db, store.prune);
  // A kill in the background, routine for the system, then blames no sender
  // whose video's frame was being read.
  ref.listen<bool>(
    appForegroundProvider,
    (_, inForeground) => store.appInForeground = inForeground,
    fireImmediately: true,
  );
  final unregisterBeforeSignOut = ref
      .watch(authServiceProvider)
      .registerBeforeSessionTeardownCallback(store.prune);
  ref.onDispose(() {
    unregisterBeforeSignOut();
    runProviderDetached(
      goneCleanup.close().whenComplete(store.dispose),
      'close kept video DM cleanup',
      logName: 'DmVideoStore',
    );
  });
  runProviderDetached(
    store.prune(),
    'prune kept video DMs',
    logName: 'DmVideoStore',
  );
  return store;
});

/// The signed-in account's choice to blur video DM previews from trusted
/// senders until played, or null when no account is signed in.
///
/// Rebuilt when the account changes, so each account reads its own choice.
final dmVideoBlurPreferenceServiceProvider =
    Provider<DmVideoBlurPreferenceService?>((ref) {
      final account = ref.watch(currentAccountIdProvider);
      if (account == null || account.isEmpty) return null;
      final service = DmVideoBlurPreferenceService(
        ref.watch(sharedPreferencesProvider),
        account: account,
      );
      ref.onDispose(service.dispose);
      return service;
    });

/// Whether video DM cards from trusted senders show a blurred preview until
/// played. False when no account is signed in.
final dmVideoBlurPreviewsEnabledProvider =
    NotifierProvider<DmVideoBlurPreviewsEnabled, bool>(
      DmVideoBlurPreviewsEnabled.new,
    );

/// Publishes [DmVideoBlurPreferenceService.blurVideoPreviews] as it changes.
class DmVideoBlurPreviewsEnabled extends Notifier<bool> {
  @override
  bool build() {
    final service = ref.watch(dmVideoBlurPreferenceServiceProvider);
    if (service == null) return false;
    listenForProviderLifetime(
      ref,
      service,
      () => state = service.blurVideoPreviews,
    );
    return service.blurVideoPreviews;
  }
}

/// The signed-in account's memory of the video DMs it played this session,
/// or null when no account is signed in.
///
/// Rebuilt empty when the account changes, so a played video's preview is
/// blurred again after an account switch or a restart.
final dmVideoPreviewMemoryProvider = Provider<DmVideoPreviewMemory?>((ref) {
  final account = ref.watch(currentAccountIdProvider);
  if (account == null || account.isEmpty) return null;
  final memory = DmVideoPreviewMemory();
  ref.onDispose(memory.dispose);
  return memory;
});

/// Whether a kept video's message is gone for [owner]: retracted, as the
/// thread no longer shows it, or removed with its conversation. A missing
/// row alone says nothing, since an account switch clears the rows and the
/// messages download again; [dmVideoConversationRemoved] covers one whose
/// conversation was removed meanwhile.
Future<bool> Function(String messageId) dmVideoMessageGone(
  AppDatabase db,
  String owner,
) => (messageId) async {
  final removed = await db.removedMessageIdsDao.contains(
    rumorId: messageId,
    ownerPubkey: owner,
  );
  return removed ||
      await db.directMessagesDao.isRetracted(messageId, ownerPubkey: owner);
};

/// Runs [prune] after a DM row in [db] changes or a removed message is
/// recorded, so a retracted or removed message's kept video goes soon after,
/// not only at the next launch.
DmVideoGoneCleanup pruneWhenDmVideoMessagesGo(
  AppDatabase db,
  Future<void> Function() prune,
) => DmVideoGoneCleanup(changes: dmVideoMessageChanges(db), prune: prune);

/// Owns the delayed cleanup and drains it before its store is disposed.
final class DmVideoGoneCleanup {
  /// Starts the audited cleanup, retaining pending work for [close].
  DmVideoGoneCleanup({
    required Stream<void> changes,
    required Future<void> Function() prune,
    Duration cleanupDelay = DmVideoStore.goneCleanupDelay,
  }) : _prune = prune {
    _subscription = changes.listen((_) {
      if (_closed) return;
      _pending = true;
      // Audit, not debounce: continuing writes must not starve cleanup.
      _timer ??= Timer(cleanupDelay, () {
        _timer = null;
        _pending = false;
        final running = Future<void>.sync(_prune);
        _running = running;
        runProviderDetached(
          running,
          'prune kept video DMs after a message went',
          logName: 'DmVideoStore',
        );
      });
    });
  }

  final Future<void> Function() _prune;
  late final StreamSubscription<void> _subscription;
  Timer? _timer;
  bool _closed = false;
  bool _pending = false;
  Future<void>? _running;
  Future<void>? _closing;

  /// Stops listening, immediately flushes a change still waiting out the
  /// audit delay, and awaits any cleanup already running. Repeated calls
  /// share one close. This reads the database as it is at close time: an
  /// account switch that already cleared DM rows cannot recover a retraction
  /// from those rows, while conversation-removal tombstones remain available.
  /// Sign-out and the account swap prune the store before clearing them, so
  /// this covers what changed after that prune.
  Future<void> close() {
    _closed = true;
    _timer?.cancel();
    _timer = null;
    return _closing ??= _close();
  }

  Future<void> _close() async {
    await _subscription.cancel();
    // A cleanup that failed was reported where it ran.
    await _running?.then<void>((_) {}, onError: (Object _) {});
    if (_pending) {
      _pending = false;
      await _prune();
    }
  }
}

/// Whether [owner] removed the conversation [conversationId] at or after
/// [sentAt], the rule the DM history download applies to old messages. A
/// kept video's message is then gone even when no row is left to say so, as
/// when an account switch cleared the rows but kept the conversation.
Future<bool> Function(String conversationId, int sentAt)
dmVideoConversationRemoved(AppDatabase db, String owner) =>
    (conversationId, sentAt) async {
      final removedAt = await db.removedConversationsDao.removedAtFor(
        conversationId: conversationId,
        ownerPubkey: owner,
      );
      return removedAt != null && sentAt <= removedAt;
    };

/// Writes that can make a kept video's message gone: a retraction marks its
/// row, an update, and removing its conversation records the conversation
/// and the ids of its messages. A new message is none of these.
Stream<void> dmVideoMessageChanges(AppDatabase db) => db
    .tableUpdates(
      TableUpdateQuery.allOf([
        TableUpdateQuery.onTable(
          db.directMessages,
          limitUpdateKind: UpdateKind.update,
        ),
        TableUpdateQuery.onTable(
          db.removedMessageIds,
          limitUpdateKind: UpdateKind.insert,
        ),
        TableUpdateQuery.onTable(db.removedConversations),
      ]),
    )
    .map((_) {});

/// Gallery picker used to choose a video to attach to a DM.
///
/// Extracted behind a provider so the composer's pick-and-send path can be
/// driven by a fake in widget tests; `ImagePicker` talks to a platform plugin
/// that no test binding provides.
final dmVideoPickerProvider = Provider<ImagePicker>((ref) => ImagePicker());

/// Gallery picker used to bring saved clips back into the clip library.
///
/// A provider for the same reason as [dmVideoPickerProvider]: widget tests
/// drive the library's import path with a fake.
final libraryVideoPickerProvider = Provider<ImagePicker>(
  (ref) => ImagePicker(),
);

/// Reads the preview frame of a video picked for the clip library's gallery
/// import, so the import page can show which clip each row is.
///
/// A provider so widget tests can replace the native thumbnailer.
final galleryClipThumbnailLoaderProvider = Provider<GalleryClipThumbnailLoader>(
  (ref) =>
      (path) async =>
          (await VideoThumbnailService.extractThumbnailBytes(videoPath: path))
              ?.bytes,
);

/// Unified resolver for fetching a [VideoEvent] by its event id, with
/// in-memory → personal cache → relay fallback. See [VideoEventResolver].
@Riverpod(keepAlive: true)
VideoEventResolver videoEventResolver(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final videoEventService = ref.watch(videoEventServiceProvider);
  final personalEventCache = ref.watch(personalEventCacheServiceProvider);
  final authService = ref.watch(authServiceProvider);

  return VideoEventResolver(
    videoEventService: videoEventService,
    personalEventCache: personalEventCache,
    subscribe: nostrService.subscribe,
    viewerPubkeyHex: () => authService.currentPublicKeyHex,
  );
}

/// Service that orchestrates the video-metadata-edit republish flow.
@riverpod
VideoMetadataUpdateService videoMetadataUpdateService(Ref ref) {
  final nostrClient = ref.watch(nostrServiceProvider);
  final flashCheckService = ref.watch(flashCheckServiceProvider);
  final profileRepository = ref.watch(profileRepositoryProvider);
  return VideoMetadataUpdateService(
    authService: ref.watch(authServiceProvider),
    blossomService: ref.watch(blossomUploadServiceProvider),
    relayPublisher: SignedEventRelayPublisher(
      nostrClient: nostrClient,
      trustedRelayUrl: ref.watch(currentEnvironmentProvider).relayUrl,
    ),
    personalEventCache: ref.watch(personalEventCacheServiceProvider),
    videoEventService: ref.watch(videoEventServiceProvider),
    readLatestRevision: ref
        .watch(videosRepositoryProvider)
        .fetchLatestVideoRevision,
    collaboratorInviteService: CollaboratorInviteService(
      dmRepository: ref.watch(dmRepositoryProvider),
      l10n: currentAppL10n(ref.read(sharedPreferencesProvider)),
    ),
    mentionResolutionService: profileRepository == null
        ? null
        : MentionResolutionService(profileRepository: profileRepository),
    checkPublishedVideoFlashes: (video) async {
      final videoUrl = video.videoUrl;
      if (videoUrl == null || videoUrl.isEmpty) return null;
      return flashCheckService.checkPublishedVideo(
        videoUrl: videoUrl,
        cacheKey: video.id,
      );
    },
  );
}

/// Broken video tracker service for filtering non-functional videos.
///
/// `keepAlive: true` so this stays the single instance per identity —
/// [videoEventServiceProvider] attaches it to `VideoEventService` for
/// `filterVideoList`, and [deadMediaFeedGuardProvider] must mark broken
/// videos on that *same* instance. Without `keepAlive`, this autodisposes
/// once its initial watchers drop, so a later read can rebuild a fresh
/// tracker that `VideoEventService` never sees — the home feed would then
/// mark an item broken without it ever being filtered. See #5953 review.
///
/// It does rebuild on every auth transition, by design: the marks are stored
/// per pubkey so one account's prunes cannot hide videos from another. That is
/// safe only because [videoEventServiceProvider] reattaches the new tracker
/// through a `ref.listen` rather than capturing one at build time.
@Riverpod(keepAlive: true)
Future<BrokenVideoTracker> brokenVideoTracker(Ref ref) async {
  ref.watch(currentAuthStateProvider);
  final ownerPubkey = ref.watch(authServiceProvider).currentPublicKeyHex;
  final tracker = BrokenVideoTracker(ownerPubkey: ownerPubkey);
  ref.onDispose(tracker.dispose);
  await tracker.initialize();
  return tracker;
}

/// Guard that HEAD-confirms a feed item's media is 404 and verifies moderation
/// says the blob is `blocked` before marking it broken. A canonical API 404
/// is session-only and does not persist. Reuses the singleton
/// [brokenVideoTrackerProvider] so a mark here is visible to every surface's
/// `filterVideoList`. See #5953 / #6251.
///
/// `keepAlive: true` for the same reason as [brokenVideoTrackerProvider]: the
/// fullscreen feed reads this imperatively from a BLoC callback, and an
/// autoDispose future provider that nothing listens to is disposed right after
/// each `ref.read`, so `asData` is always null and the prune never fires. It
/// worked only while an unrelated widget happened to be watching it.
@Riverpod(keepAlive: true)
Future<DeadMediaFeedGuard> deadMediaFeedGuard(Ref ref) async {
  // Watched before the await. A dispose *or* a rebuild during the suspension
  // replaces the element's `ref`, and any `ref` use after that throws
  // UnmountedRefException — which lands in an orphaned future, so the guard
  // silently never resolves and the prune stops firing.
  final moderationStatusService = ref.watch(
    videoModerationStatusServiceProvider,
  );
  final funnelcakeClient = ref.watch(funnelcakeApiClientProvider);
  final tracker = await ref.watch(brokenVideoTrackerProvider.future);
  return DeadMediaFeedGuard(
    brokenVideoTracker: tracker,
    moderationStatusService: moderationStatusService,
    eventMissingChecker: (videoId) async =>
        await funnelcakeClient.getVideoEvent(videoId) == null,
  );
}

/// Stable gate over [videoEventServiceProvider], [brokenVideoTrackerProvider]
/// and [deadMediaFeedGuardProvider] for BLoCs that outlive the widget that
/// created them.
///
/// Never rebuilds: it only listens. Each per-identity dependency is attached
/// as it resolves and re-attached after an auth transition, so a bound method
/// captured once in `BlocProvider.create` keeps reading the current identity's
/// state — without the bloc holding a `WidgetRef`, which throws once the
/// launching screen is unmounted (#9341). Same reattach shape as
/// [videoEventServiceProvider]'s tracker listener.
@Riverpod(keepAlive: true)
FeedUnavailabilityGate feedUnavailabilityGate(Ref ref) {
  final gate = FeedUnavailabilityGate();
  ref.onDispose(gate.dispose);
  ref.listen(videoEventServiceProvider, (_, next) {
    gate.attachVideoEventService(next);
  }, fireImmediately: true);
  ref.listen(brokenVideoTrackerProvider, (_, next) {
    gate.attachTracker(next.asData?.value);
  }, fireImmediately: true);
  ref.listen(deadMediaFeedGuardProvider, (_, next) {
    gate.attachGuard(next.asData?.value);
  }, fireImmediately: true);
  return gate;
}

/// Provider for VideoLocalStorage instance (SQLite-backed)
///
/// Creates a DbVideoLocalStorage for caching video events locally.
/// Used by VideosRepository for cache-first lookups.
///
/// Uses:
/// - NostrEventsDao from databaseProvider (for SQLite storage)
@Riverpod(keepAlive: true)
VideoLocalStorage videoLocalStorage(Ref ref) {
  final db = ref.watch(databaseProvider);
  return DbVideoLocalStorage(dao: db.nostrEventsDao);
}

/// The signed-in account, for a filter that runs per video after [ref]'s
/// provider may have rebuilt.
///
/// The session knows the account before the client's key cache fills
/// (#8321). A replaced provider's Ref can no longer read it, but a feed that
/// captured the old instance keeps using it: signer readiness alone rebuilds
/// this provider for the same account. Those reads fall back to the auth
/// service's live identity, so the owner keeps the owner's exemptions.
String? _signedInViewer(Ref ref, AuthService authService) => ref.mounted
    ? ref.read(nostrSessionProvider).signedInPubkey
    : authService.currentPublicKeyHex;

/// Decides which videos the viewer sees, for videos from relays and from the
/// REST API alike.
///
/// Reads the blocks, settings and labels at each call, so a change applies to
/// the next video without a rebuild. [videosRepositoryProvider] still watches
/// the version providers, to drop the pages it filtered under old settings.
final videoVisibilityPolicyProvider = Provider<VideoVisibilityPolicy>((ref) {
  final authService = ref.watch(authServiceProvider);
  // Listened to, because the tracker loads after the first feeds and an auth
  // transition replaces it. See #5237 / #6251.
  BrokenVideoTracker? brokenVideoTracker;
  ref.listen(brokenVideoTrackerProvider, (_, next) {
    next.whenData((tracker) => brokenVideoTracker = tracker);
    if (next.hasError) {
      Log.error(
        'Failed to attach broken video tracker to the visibility policy: '
        '${next.error}',
        name: 'VideoVisibilityPolicy',
        category: LogCategory.system,
        error: next.error,
        stackTrace: next.stackTrace,
      );
    }
  }, fireImmediately: true);

  return createVideoVisibilityPolicy(
    blocklistRepository: ref.watch(contentBlocklistRepositoryProvider),
    contentFilterService: ref.watch(contentFilterServiceProvider),
    moderationLabelService: ref.watch(moderationLabelServiceProvider),
    divineHostFilterService: ref.watch(divineHostFilterServiceProvider),
    provenanceFilterService: ref.watch(videoProvenanceFilterServiceProvider),
    feedAspectRatioPreferenceService: ref.watch(
      feedAspectRatioPreferenceServiceProvider,
    ),
    brokenVideoTracker: () => brokenVideoTracker,
    viewerPubkey: () => _signedInViewer(ref, authService),
  );
});

/// Provider for VideosRepository instance
///
/// Creates a VideosRepository for loading video feeds with pagination.
/// Works without authentication for public feeds.
///
/// Rebuilds (yielding a fresh in-memory cache) when content filter, aspect
/// ratio, Divine-host, camera-verified, or seen-video filter preferences
/// change. Version and flag-state providers trigger rebuilds because the
/// underlying services are long-lived ChangeNotifiers that keep their identity
/// when preferences change.
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - VideoLocalStorage for cache-first lookups and caching results
/// - [videoVisibilityPolicyProvider] for which videos the viewer sees
/// - FunnelcakeApiClient for trending/popular video sorting
@Riverpod(keepAlive: true)
VideosRepository videosRepository(Ref ref) {
  // Watch version providers to trigger rebuild on preference changes.
  // These increment when a filter service or FeedAspectRatioPreference
  // notifies, ensuring a fresh repository (with empty InMemoryFeedCache)
  // is created after any filter toggle.
  ref.watch(contentFilterVersionProvider);
  ref.watch(divineHostFilterVersionProvider);
  ref.watch(videoProvenanceFilterVersionProvider);

  final nostrClient = ref.watch(nostrServiceProvider);
  final authService = ref.watch(authServiceProvider);
  final localStorage = ref.watch(videoLocalStorageProvider);
  final funnelcakeClient = ref.watch(funnelcakeApiClientProvider);
  final seenVideosService = ref.watch(seenVideosServiceProvider);
  final clientSeenFilteringEnabled = () {
    try {
      // The service keeps its identity when flags change. Watch the resolved
      // flag so toggling it replaces this repository and its feed cache.
      return ref.watch(
        isFeatureEnabledProvider(FeatureFlag.clientSeenFiltering),
      );
    } catch (_) {
      return true;
    }
  }();
  final videoEventService = ref.watch(videoEventServiceProvider);

  final repository = VideosRepository(
    nostrClient: nostrClient,
    localStorage: localStorage,
    visibilityPolicy: ref.watch(videoVisibilityPolicyProvider),
    deletedFilter: videoEventService.isVideoEventKnownDeleted,
    removedVideoIds: videoEventService.removedVideoIds,
    replacedVideos: videoUpdatesOf(videoEventService),
    funnelcakeApiClient: funnelcakeClient,
    // The build switch is fixed for the process; the account gate is read per
    // request so resolving protected-minor status never rebuilds this
    // repository (and resets its feeds) after cold start.
    classicRecommendationsEnabled: adaptiveClassicsEnabled,
    classicRecommendationsAllowed: () =>
        ref.mounted && ref.read(adaptiveClassicsEnabledProvider),
    // These run per read, after this provider may have rebuilt. A replaced
    // repository's Ref can no longer read providers, so it reports no viewer
    // and a context that never matches: its reads end as superseded.
    classicViewerPubkey: () {
      if (!ref.mounted) return null;
      final analytics = ref.read(analyticsServiceProvider);
      return analytics.initializedAnalyticsConsent
          ? authService.currentPublicKeyHex
          : null;
    },
    classicContextKey: () {
      if (!ref.mounted) return Object();
      final analytics = ref.read(analyticsServiceProvider);
      return (analytics, analytics.privacyGeneration);
    },
    inMemoryFeedCache: InMemoryFeedCache(),
    viewerPubkey: () => _signedInViewer(ref, authService),
    seenVideoLookup: clientSeenFilteringEnabled
        ? SeenVideoLookup(
            wasSeenRecently: seenVideosService.wasSeenRecently,
            initialize: seenVideosService.initializeForFeed,
            initializePage: seenVideosService.initializeForFeed,
          )
        : null,
  );

  // Clear the in-memory feed cache (home + per-author) on logout/account
  // switch — the repository owns its cache. Replaces the deleted
  // profile_feed_session_cache auth-flip clear. Filter toggles already rebuild
  // this provider with a fresh cache, so this listener covers only the auth path.
  ref.listen<AuthState>(currentAuthStateProvider, (previous, next) {
    if (next == AuthState.unauthenticated) {
      repository.clearInMemoryFeedCache();
    }
  });

  return repository;
}

/// Keeps Home's removal listener and deletion checks attached to the current
/// service without rebuilding its feed or playback during a cold start.
final Provider<Stream<VideosRepository>>
videosRepositoryIdentityStreamProvider = identityStreamOf<VideosRepository>(
  videosRepositoryProvider,
);

// =============================================================================
// LIKES REPOSITORY
// =============================================================================

/// Provider for LikesRepository instance
///
/// Always returns an instance, signed in or out. "Authenticated" is three
/// different questions here, and this provider answers them with three
/// different signals — compare [NostrSessionPhase] for the app-wide readiness
/// vocabulary.
///
/// - **Auth identity cached** — `AuthService.currentPublicKeyHex`. This is wider
///   than `NostrSessionPhase.identityKnown` because it can fall back to the key
///   container or profile. It decides *only* whether `DbLikesLocalStorage` is
///   attached. Without it likes still publish and stream, but nothing persists
///   across a restart.
/// - **Key resolved** — `NostrClient.resolvePublicKey()`, a *different* cache
///   that retries the signer at call time. Decides whether an author-scoped
///   relay query runs at all. When it yields null the repository logs and
///   keeps local state rather than filtering on an empty author (#6813).
/// - **Signer capable** — `AuthService.canPublishNostrWritesNow`, sampled per
///   call in `isOnline` below because no stream carries it. Decides whether a
///   write publishes now or queues through `PendingActionService`. This is a
///   *relay-bound* use of that predicate; `state_management.md` documents only
///   the relay-free NIP-98 one.
///
/// Rebuilt whenever `NostrService` swaps its client — sign-in, sign-out,
/// account switch, and an offline-restored session whose identity can sign
/// again — which disposes the old instance and re-runs `initialize()` on the
/// new client. The `nostrServiceProvider` watch is what carries that last one:
/// the signer upgrade keeps the same `AuthState`. A key never arrives late on
/// one client: every `NostrIdentity` answers `getPublicKey()` with its stored
/// pubkey whatever its RPC state, and the keyless client never has one, so
/// `initialize()` subscribes and syncs with the key on every client that has
/// an identity (#6838). `video_providers_signer_resolution_test` pins both.
///
/// An empty result from `syncUserReactions()` is still not proof of emptiness:
/// a read only some relays answered returns whatever arrived, and
/// `ProfileLikedVideosBloc` renders an empty sync as `success`. The guards are
/// pinned by `likes_repository_test.dart`'s `signer readiness (#6813)` and
/// `initialize` groups. A read no relay answered throws instead, pinned by
/// `likes_repository_short_read_test.dart` (#11182).
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - PersonalReactionsDao from databaseProvider (for local storage)
/// - FunnelcakeApiClient for the "Liked by" list, which resolves the whole
///   addressable coordinate rather than one revision id (#6021)
@Riverpod(keepAlive: true)
LikesRepository likesRepository(Ref ref) {
  final authService = ref.watch(authServiceProvider);

  // Watch auth state to react to auth changes (login/logout)
  // This ensures the provider rebuilds when authentication completes
  ref.watch(currentAuthStateProvider);

  final userPubkey = authService.currentPublicKeyHex;

  final nostrClient = ref.watch(nostrServiceProvider);

  // Only create localStorage if we have a valid user pubkey
  // The provider will rebuild when auth state changes
  DbLikesLocalStorage? localStorage;
  if (userPubkey != null) {
    final db = ref.watch(databaseProvider);
    localStorage = DbLikesLocalStorage(
      dao: db.personalReactionsDao,
      userPubkey: userPubkey,
    );
  }

  // Get connection status and pending action service for offline support
  final connectionStatus = ref.watch(connectionStatusServiceProvider);
  final pendingActionService = ref.watch(pendingActionServiceProvider);

  final repository = LikesRepository(
    nostrClient: nostrClient,
    localStorage: localStorage,
    blockFilter: createBlockedAuthorFilter(ref),
    funnelcakeApiClient: ref.watch(funnelcakeApiClientProvider),
    errorReporter: (error, stackTrace, {required site}) {
      unawaited(
        ref
            .read(crashReportingServiceProvider)
            .recordError(
              error,
              stackTrace,
              reason: 'LikesRepository.$site',
            ),
      );
    },
    isOnline: () =>
        connectionStatus.isOnline && authService.canPublishNostrWritesNow,
    queueOfflineAction: pendingActionService != null
        ? ({
            required bool isLike,
            required String eventId,
            required String authorPubkey,
            String? addressableId,
            int? targetKind,
          }) async {
            await pendingActionService.queueAction(
              type: isLike ? PendingActionType.like : PendingActionType.unlike,
              targetId: eventId,
              authorPubkey: authorPubkey,
              addressableId: addressableId,
              targetKind: targetKind,
            );
          }
        : null,
    queuedLikeActions: pendingActionService?.getUnsettledLikeActions,
  );

  // Register executors with pending action service for sync
  if (pendingActionService != null) {
    pendingActionService.registerExecutor(
      PendingActionType.like,
      (action) => repository.executeLikeAction(
        eventId: action.targetId,
        authorPubkey: action.authorPubkey ?? '',
        addressableId: action.addressableId,
        targetKind: action.targetKind,
      ),
    );
    pendingActionService.registerExecutor(
      PendingActionType.unlike,
      (action) => repository.executeUnlikeAction(
        action.targetId,
        addressableId: action.addressableId,
      ),
    );
    // A vote the queue gives up on is undone locally, so the heart and the
    // vote totals stop showing it (#10922).
    pendingActionService.registerFailureHandler(
      PendingActionType.like,
      (action) => repository.abandonLikeAction(
        action.targetId,
        addressableId: action.addressableId,
      ),
    );
    pendingActionService.registerFailureHandler(
      PendingActionType.unlike,
      (action) => repository.abandonUnlikeAction(
        action.targetId,
        addressableId: action.addressableId,
      ),
    );
  }

  // Initialize: load from local storage + set up persistent subscription
  runProviderDetached(
    repository.initialize(),
    'initialize likes',
    logName: 'LikesRepository',
  );

  ref.onDispose(repository.dispose);

  return repository;
}

/// Provider for RepostsRepository instance
///
/// Manages user reposts (Kind 16 generic reposts). Same auth shape as
/// [likesRepositoryProvider] — see its doc for which signal gates what, and
/// for why a key never arrives late on one client (#6838).
///
/// One asymmetry worth knowing: `RepostsRepository.initialize()` loads local
/// storage and subscribes, but calls no reconciliation sync. `syncUserReposts()`
/// is a separate entry point this provider never invokes, so reposts are
/// reconciled only where a caller asks for it.
///
/// `PersonalRepostsDao` below is attached only when an identity is known.
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - PersonalRepostsDao from databaseProvider (for local storage)
final repostsRepositoryProvider = Provider<RepostsRepository>(
  repostsRepository,
  name: 'repostsRepositoryProvider',
);

RepostsRepository repostsRepository(Ref ref) {
  final authService = ref.watch(authServiceProvider);

  // Watch auth state to react to auth changes (login/logout)
  ref.watch(currentAuthStateProvider);

  final userPubkey = authService.currentPublicKeyHex;

  final nostrClient = ref.watch(nostrServiceProvider);

  // Only create localStorage if we have a valid user pubkey
  // The provider will rebuild when auth state changes
  DbRepostsLocalStorage? localStorage;
  if (userPubkey != null) {
    final db = ref.watch(databaseProvider);
    localStorage = DbRepostsLocalStorage(
      dao: db.personalRepostsDao,
      userPubkey: userPubkey,
    );
  }

  // Get connection status and pending action service for offline support
  final connectionStatus = ref.watch(connectionStatusServiceProvider);
  final pendingActionService = ref.watch(pendingActionServiceProvider);

  final repository = RepostsRepository(
    nostrClient: nostrClient,
    funnelcakeApiClient: ref.watch(funnelcakeApiClientProvider),
    localStorage: localStorage,
    blockFilter: createBlockedAuthorFilter(ref),
    errorReporter: (error, stackTrace, {required site}) {
      unawaited(
        ref
            .read(crashReportingServiceProvider)
            .recordError(
              error,
              stackTrace,
              reason: 'RepostsRepository.$site',
            ),
      );
    },
    isOnline: () =>
        connectionStatus.isOnline && authService.canPublishNostrWritesNow,
    queueOfflineAction: pendingActionService != null
        ? ({
            required bool isRepost,
            required String addressableId,
            required String originalAuthorPubkey,
            String? eventId,
          }) async {
            await pendingActionService.queueAction(
              type: isRepost
                  ? PendingActionType.repost
                  : PendingActionType.unrepost,
              targetId: addressableId,
              authorPubkey: originalAuthorPubkey,
              addressableId: addressableId,
            );
          }
        : null,
  );

  // Register executors with pending action service for sync
  if (pendingActionService != null) {
    pendingActionService.registerExecutor(
      PendingActionType.repost,
      (action) => repository.executeRepostAction(
        addressableId: action.addressableId ?? action.targetId,
        originalAuthorPubkey: action.authorPubkey ?? '',
      ),
    );
    pendingActionService.registerExecutor(
      PendingActionType.unrepost,
      (action) => repository.executeUnrepostAction(
        action.addressableId ?? action.targetId,
      ),
    );
  }

  // Initialize: load from local storage + set up persistent subscription
  runProviderDetached(
    repository.initialize(),
    'initialize reposts',
    logName: 'RepostsRepository',
  );

  ref.onDispose(repository.dispose);

  return repository;
}
