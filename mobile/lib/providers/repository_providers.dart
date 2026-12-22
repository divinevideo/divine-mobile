// ABOUTME: Repository Riverpod providers split from app_providers.dart
// ABOUTME: Badge, follow, profile, categories, hashtag, curated, people-lists,
// ABOUTME: bookmark, mute, dm, comments — plus CuratedListsState notifier

import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:categories_repository/categories_repository.dart';
import 'package:challenge_protocol/challenge_protocol.dart' as challenge;
import 'package:clock/clock.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:curation_repository/curation_repository.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:feed_tuning_repository/feed_tuning_repository.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, listEquals, visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart'
    show LatestAddressableEvents, NostrClient;
import 'package:nostr_sdk/event.dart' as nostr;
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show EventVerifyIsolate, NativeEventVerifyWorker;
import 'package:openvine/config/app_config.dart';
import 'package:openvine/config/badge_issuers.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/hive_box_names.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/feature_flags/services/feature_flag_service.dart';
import 'package:openvine/models/auth_state.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/bookmark_signer_adapter.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/crash_reporting_provider.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/followed_people_lists_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/notifications_providers.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/profile_api_cache_provider.dart';
import 'package:openvine/providers/profile_pins_signer_adapter.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/provider_identity_stream.dart';
import 'package:openvine/providers/relay_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/vanished_pubkeys_mirror_provider.dart';
import 'package:openvine/providers/video_address_lookup.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/repositories/profile_pins_repository.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/services/challenges/challenge_app_session.dart';
import 'package:openvine/services/challenges/challenge_video_policy.dart';
import 'package:openvine/services/challenges/sqlite_challenge_store.dart';
import 'package:openvine/services/community_content_warning_constants.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/curated_lists/curated_list_default_signed_intent_store.dart';
import 'package:openvine/services/curated_lists/curated_list_draft_archive.dart';
import 'package:openvine/services/curated_lists/curated_list_session_coordinator.dart';
import 'package:openvine/services/dm_notify_http_client.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:openvine/services/hive_box_opener.dart';
import 'package:openvine/services/immediate_completion_helper.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:openvine/services/notify_subscriptions_unfollow_cleanup.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:openvine/services/pending_action_service.dart';
import 'package:openvine/services/relay_discovery_service.dart';
import 'package:openvine/services/video_moderation_status_service.dart';
import 'package:openvine/utils/search_utils.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:poll_repository/poll_repository.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rsvp_repository/rsvp_repository.dart';
import 'package:rxdart/rxdart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:video_responses_repository/video_responses_repository.dart';

part 'repository_providers.g.dart';

final badgeRepositoryProvider = Provider<BadgeRepository>((ref) {
  final authService = ref.watch(authServiceProvider);
  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
  final accountWrites = ref.watch(accountStateWriteBarrierProvider);
  final accountClosers = <Future<void> Function()>[];
  var subscriptionAccount = authService.currentPublicKeyHex;
  final repository = BadgeRepository(
    funnelcakeApiClient: ref.watch(badgeCatalogueApiClientProvider),
    discoveryVerifierSpawner: kIsWeb
        ? NativeEventVerifyWorker.spawn
        : EventVerifyIsolate.spawn,
    discoveryIssuerPubkeys: const [kDivineBadgeIssuerPubkey],
    nostrClient: ref.watch(nostrServiceProvider),
    sharedPreferences: ref.watch(sharedPreferencesProvider),
    currentPubkey: () => authService.currentPublicKeyHex,
    signEvent: authService.createAndSignEvent,
    signer: () => authService.requireIdentity,
    onAccountCreated: (owner, close) {
      accountClosers.add(accountWrites.register(owner, close));
    },
    sessionChanges: authService.authStateStream
        .where((state) {
          final account = authService.currentPublicKeyHex;
          // The repository checks account ownership at each read boundary.
          // Only sign-out needs a separate signal for same-account re-login.
          // An upgrade nudge or a queued predecessor transition must not reset
          // a successor account's read that has already started.
          final ended =
              state == AuthState.unauthenticated &&
              (account == subscriptionAccount ||
                  account == null ||
                  account.isEmpty);
          subscriptionAccount = account;
          return ended;
        })
        .map((_) {}),
    definitionRelayUrl: ref.watch(currentEnvironmentProvider).relayUrl,
    // Read through the repository rather than a snapshot: the hide buckets
    // are mutated in place, so a block made after this provider was built
    // still takes effect on the next badge load.
    isHiddenPubkey: blocklistRepository.shouldFilterFromFeeds,
  );
  ref.onDispose(() {
    for (final close in accountClosers) {
      runProviderDetached(
        close(),
        'close badge account state',
        logName: 'BadgeRepository',
      );
    }
    runProviderDetached(
      repository.dispose(),
      'close badge repository',
      logName: 'BadgeRepository',
    );
  });
  return repository;
});

/// The polls on videos, read through the app's relays and voted on as the
/// signed-in account.
final pollRepositoryProvider = Provider<PollRepository>((ref) {
  final authService = ref.watch(authServiceProvider);
  return PollRepository(
    nostrClient: ref.watch(nostrServiceProvider),
    signEvent: authService.createAndSignEvent,
    currentPubkey: () => authService.currentPublicKeyHex,
    funnelcakeApiClient: ref.watch(funnelcakeApiClientProvider),
    // Named in a vote's `e` tag, the same relay the publisher names on a poll.
    relayUrl: ref.watch(currentEnvironmentProvider).relayUrl,
  );
});

/// The calendar events RSVP stickers point to and the RSVPs on them, read
/// and published through the app's relays as the signed-in account. Who is
/// coming leaves out the accounts the content policy hides, as comments do,
/// and a protected minor may not plan or join an event, as they may not send
/// messages.
final rsvpRepositoryProvider = Provider<RsvpRepository>((ref) {
  final authService = ref.watch(authServiceProvider);
  // Read through the container when asked, not watched: a verdict must not
  // replace the repository under an answer on its way, and an instance a
  // rebuild replaced can still be asked by the answer it is sending.
  final container = ref.container;
  return RsvpRepository(
    nostrClient: ref.watch(nostrServiceProvider),
    signEvent: authService.createAndSignEvent,
    currentPubkey: () => authService.currentPublicKeyHex,
    blockFilter: createBlockedAuthorFilter(ref),
    isRestricted: () => container.read(isDmRestrictedProvider),
  );
});

/// The videos responding to a video, its video replies and the answers to
/// its Add yours, read through the app's relays, and the replies its creator
/// pinned or hid, saved as the signed-in account.
final videoResponsesRepositoryProvider = Provider<VideoResponsesRepository>((
  ref,
) {
  final authService = ref.watch(authServiceProvider);
  return VideoResponsesRepository(
    nostrClient: ref.watch(nostrServiceProvider),
    signEvent: authService.createAndSignEvent,
    funnelcakeApiClient: ref.watch(funnelcakeApiClientProvider),
    latestEvents: ref.watch(latestAddressableEventsProvider),
  );
});

/// The newest version of each addressable event the app read or published,
/// shared by the replies writer of [videoResponsesRepositoryProvider] and the
/// comment moderation writer of [commentModerationRepositoryProvider]: both
/// replace a video's `divine:replies:` event, and the relay may not serve
/// one's publish back before the other builds on it.
final latestAddressableEventsProvider = Provider<LatestAddressableEvents>((
  ref,
) {
  final events = LatestAddressableEvents();
  ref.onDispose(
    () => runProviderDetached(
      events.dispose(),
      'close addressable event revisions',
      logName: 'LatestAddressableEvents',
    ),
  );
  return events;
});

/// Invalidates consumers only for the requested video's moderation scope.
final StreamProviderFamily<int, String> commentModerationRevisionProvider =
    StreamProvider.autoDispose.family<int, String>(
      (ref, coordinate) => ref
          .watch(commentModerationRepositoryProvider)
          .watchModeration(rootAddressableId: coordinate),
    );

/// The badges someone shows on their profile, saved ones first.
final StreamNotifierProviderFamily<
  ProfileAcceptedBadgesNotifier,
  List<ProfileBadgeViewData>,
  String
>
profileAcceptedBadgesProvider = StreamNotifierProvider.autoDispose
    .family<ProfileAcceptedBadgesNotifier, List<ProfileBadgeViewData>, String>(
      ProfileAcceptedBadgesNotifier.new,
    );

/// Reads the badges [pubkey] shows on their profile.
class ProfileAcceptedBadgesNotifier
    extends StreamNotifier<List<ProfileBadgeViewData>> {
  /// Reads the badges of [pubkey].
  ProfileAcceptedBadgesNotifier(this.pubkey);

  /// Hex pubkey of the profile.
  final String pubkey;

  @override
  Stream<List<ProfileBadgeViewData>> build() => ref
      .watch(badgeRepositoryProvider)
      .watchAcceptedBadgesForProfile(
        pubkey,
        // Read again, as when the relays connect: start from what is shown,
        // so no badge moves or vanishes while the sources answer again.
        showing: state.value,
      );
}

/// Cached following list loaded directly from SharedPreferences.
///
/// Available immediately after authentication (no NostrClient needed).
/// This provides the follow list from the previous session for instant
/// feed display. The full FollowRepository will update this when ready.
@Riverpod(keepAlive: true)
List<String> cachedFollowingList(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final pubkey = authService.currentPublicKeyHex;
  if (pubkey == null || pubkey.isEmpty) return const [];

  final prefs = ref.watch(sharedPreferencesProvider);
  final key = FollowingCacheRecord.storageKey(pubkey);
  final cached = prefs.getString(key);
  if (cached == null) return const [];

  try {
    return FollowingCacheRecord.decode(cached).pubkeys;
  } catch (e) {
    return const [];
  }
}

/// Provider for FollowRepository instance
///
/// Creates a FollowRepository for managing follow relationships.
/// Non-nullable: the repository works without keys at construction time.
/// Cache-backed own-list streams emit an error when no account can be
/// resolved. Write operations check keys.
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - PersonalEventCacheService (for caching contact list events)
@Riverpod(keepAlive: true)
FollowRepository followRepository(Ref ref) {
  final nostrClient = ref.watch(nostrServiceProvider);
  final personalEventCache = ref.watch(personalEventCacheServiceProvider);

  // Get connection status and pending action service for offline support
  final connectionStatus = ref.watch(connectionStatusServiceProvider);
  final pendingActionService = ref.watch(pendingActionServiceProvider);
  final authService = ref.watch(authServiceProvider);

  // Get FunnelcakeApiClient for direct API access
  final funnelcakeApiClient = ref.watch(funnelcakeApiClientProvider);

  final env = ref.watch(currentEnvironmentProvider);

  final profileStatsDao = ref.watch(databaseProvider).profileStatsDao;

  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);

  final repository = FollowRepository(
    nostrClient: nostrClient,
    // Blocked accounts are dropped from the published kind 3 (#6903).
    // The tear-off takes the signing pubkey and answers for that account
    // only, so a session cannot publish its follow list filtered against a
    // previous account's blocklist.
    blockedPubkeys: blocklistRepository.publishableBlockedPubkeysForAccount,
    isCacheInitialized: () => personalEventCache.isInitialized,
    getCachedEventsByKind: personalEventCache.getEventsByKind,
    cacheUserEvent: personalEventCache.cacheUserEvent,
    funnelcakeApiClient: funnelcakeApiClient,
    profileStatsDao: profileStatsDao,
    myFollowersDao: ref.watch(databaseProvider).myFollowersDao,
    indexerRelayUrls: env.indexerRelays,
    queryContactList: ContactListCompletionHelper.queryContactList,
    isOnline: () =>
        connectionStatus.isOnline && authService.canPublishNostrWritesNow,
    // Follower sync only reads, so a signer that is still starting must not
    // skip it the way it defers a follow.
    isConnected: () => connectionStatus.isOnline,
    queueOfflineAction: pendingActionService != null
        ? ({required bool isFollow, required String pubkey}) async {
            final type = isFollow
                ? PendingActionType.follow
                : PendingActionType.unfollow;
            await pendingActionService.queueAction(
              type: type,
              targetId: pubkey,
            );
            return pendingActionService.hasPendingAction(pubkey, type);
          }
        : null,
  );

  // Register executors with pending action service for sync
  if (pendingActionService != null) {
    pendingActionService.registerExecutor(
      PendingActionType.follow,
      (action) => repository.executeFollowAction(action.targetId),
    );
    pendingActionService.registerExecutor(
      PendingActionType.unfollow,
      (action) => repository.executeUnfollowAction(action.targetId),
    );
  }

  // Initialize asynchronously
  runProviderDetached(
    repository.initialize(),
    'initialize the follow repository',
    logName: 'FollowRepository',
  );

  // Listen for Nostr session readiness changes to re-initialize when keys become
  // available. This handles the case where the provider was created before keys
  // were loaded.
  ref.listen<NostrSessionReadiness>(nostrSessionProvider, (previous, next) {
    if (!(previous?.isReadyForActiveClient ?? false) &&
        next.isReadyForActiveClient &&
        !repository.isInitialized) {
      Log.info(
        'NostrClient became ready, re-initializing FollowRepository',
        name: 'AppProviders',
        category: LogCategory.system,
      );
      runProviderDetached(
        repository.initialize(),
        'reinitialize the follow repository after keys become ready',
        logName: 'FollowRepository',
      );
    }
  });

  ref.listen<bool>(appForegroundProvider, (previous, next) {
    if (next && previous == false) {
      runProviderDetached(
        repository.syncMyFollowers(),
        'refresh followers on app foreground',
        logName: 'FollowRepository',
      );
    }
  });

  ref.onDispose(repository.dispose);

  return repository;
}

/// Retries a contact-list broadcast withheld by an inconclusive read.
///
/// [FollowRepository] refuses to replace a kind 3 it could not read, because
/// doing so publishes an empty `content` over the user's relay list (#8265).
/// The follow is kept locally, so something has to flush it: the next follow
/// or unfollow rebroadcasts the whole list anyway, and this covers the user
/// who followed once while relays were unhealthy and has not followed since.
///
/// Both signals it listens to mean "we might be healthy again" — the session
/// becoming ready, and the app returning to the foreground. Mirrors
/// `relayListDirtyPublishBridgeProvider`, which retries the withheld
/// kind:10002 publish the same way.
final contactListDirtyBroadcastBridgeProvider = Provider<void>((ref) {
  Future<void> retryIfPending() async {
    final readiness = ref.read(nostrSessionProvider);
    if (!readiness.isReadyForActiveClient) return;
    final pubkey = readiness.pubkey;
    if (pubkey == null || pubkey.isEmpty) return;

    final repository = ref.read(followRepositoryProvider);
    if (await repository.retryPendingContactListBroadcast()) {
      Log.info(
        'Flushed a withheld kind 3 contact-list broadcast',
        name: 'ContactListDirtyBroadcastBridge',
        category: LogCategory.system,
      );
    }
  }

  ref.listen<NostrSessionReadiness>(
    nostrSessionProvider,
    (_, _) => unawaited(retryIfPending()),
  );
  ref.listen<bool>(appForegroundProvider, (previous, next) {
    if (next && previous != true) unawaited(retryIfPending());
  });

  // Relays coming back is the signal this bridge was missing. Before #8331 fed
  // ConnectionStatusService, `registerOnReconnectCallback` had no callers and
  // could not fire anyway, so a follow withheld while the pool was down sat
  // local until the user happened to background and re-foreground the app.
  final stopListeningForReconnect = ref
      .read(connectionStatusServiceProvider)
      .registerOnReconnectCallback(() => unawaited(retryIfPending()));
  ref.onDispose(stopListeningForReconnect);
});

/// Provider for [CuratedListRepository] instance.
///
/// Creates a repository that exposes subscribed curated lists via a
/// [BehaviorSubject] stream for reactive BLoC subscription. Data is
/// bridged from the legacy [CuratedListService] via [setSubscribedLists]
/// until the repository owns its own persistence (Phase 1b).
@Riverpod(keepAlive: true)
CuratedListRepository curatedListRepository(Ref ref) {
  final repository = CuratedListRepository(
    nostrClient: ref.watch(nostrServiceProvider),
    funnelcakeApiClient: ref.watch(funnelcakeApiClientProvider),
    blockFilter: createBlockedAuthorFilter(ref),
    // Policy changes must not retire the subscribed-list stream held by Home.
    // Each resolver check reads the current policy, including its final check
    // after asynchronous REST/relay work. Real client replacements still
    // dispose this repository and deny late previews through the mounted gate.
    videoFilter: (video) =>
        !ref.mounted || ref.read(curatedListThumbnailFilterProvider)(video),
    checkThumbnail: (video) async {
      try {
        if (!ref.mounted) return null;
        if (!ref.read(
          isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
        )) {
          return true;
        }
        final labels = ref.read(communityContentLabelServiceProvider);
        await labels.prefetchListThumbnail(video);
        // Never authorize an image from a retired account or label service.
        if (!ref.mounted ||
            !identical(
              ref.read(communityContentLabelServiceProvider),
              labels,
            )) {
          return null;
        }
        if (labels.warnLabelsFor(video).isNotEmpty) return false;
        return labels.hasCompleteResultFor(video) ? true : null;
      } on Object catch (error, stackTrace) {
        // The resolver awaits every check together, so a throw here would
        // blank every list instead of leaving this one slot empty.
        Log.error(
          'List thumbnail warning check failed for video ${video.id}: $error',
          name: 'CuratedListRepository',
          category: LogCategory.system,
          error: error,
          stackTrace: stackTrace,
        );
        final reportable = asReportableError(
          error,
          context: 'CuratedListRepository.checkThumbnail',
        );
        if (reportable != null && ref.mounted) {
          unawaited(
            ref
                .read(crashReportingServiceProvider)
                .recordError(
                  reportable,
                  stackTrace,
                  reason: 'CuratedListRepository.checkThumbnail',
                ),
          );
        }
        return null;
      }
    },
    thumbnailStillAllowed: (video) {
      if (!ref.mounted) return false;
      if (!ref.read(
        isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
      )) {
        return true;
      }
      final labels = ref.read(communityContentLabelServiceProvider);
      final validity = labels.remainingValidity(video);
      if (validity == null ||
          !labels.hasCompleteResultFor(video) ||
          labels.warnLabelsFor(video).isNotEmpty) {
        return false;
      }
      ref
          .read(_listThumbnailWarningTokenProvider.notifier)
          .record(video, validity);
      return true;
    },
    // The same read the series player uses, so a cover and the episode behind
    // it follow the same moderation labels.
    videosReader: (videoIds, {required onContentFiltered}) async => ref.mounted
        ? await ref
              .read(videosRepositoryProvider)
              .getVideosForList(
                videoIds,
                includeFeedShape: false,
                onContentFiltered: onContentFiltered,
              )
        : const [],
    // Lightweight token per policy version so the repository cache never holds
    // a strong reference to retired filter closures and their VideosRepository.
    videoPolicy: () =>
        ref.mounted ? ref.read(curatedListThumbnailPolicyTokenProvider) : null,
  );

  ref.listen(curatedListThumbnailPolicyTokenProvider, (_, _) {
    repository.clearSeriesEpisodeCovers();
  });

  // Bridge: push curated list updates from legacy service into repository
  ref.listen(curatedListsStateProvider, (_, next) {
    syncCuratedListRepositoryBridge(
      repository,
      ref.read(curatedListsStateProvider.notifier).service,
      viewerPubkey: ref.read(authServiceProvider).currentPublicKeyHex,
      isDataReady: !next.isLoading && !next.hasError && next.hasValue,
    );
  }, fireImmediately: true);

  ref.onDispose(repository.dispose);
  return repository;
}

/// Counts deletions the video service learns, so resolved previews retire.
final videoDeletionVersionProvider =
    NotifierProvider<VideoDeletionVersion, int>(VideoDeletionVersion.new);

class VideoDeletionVersion extends Notifier<int> {
  @override
  int build() {
    final service = ref.watch(videoEventServiceProvider);
    final removedSubscription = service.removedVideoIds.listen((_) => state++);
    final tombstoneSubscription = service.deletionTombstonesChanged.listen(
      (_) => state++,
    );
    ref
      ..onDispose(removedSubscription.cancel)
      ..onDispose(tombstoneSubscription.cancel);
    return 0;
  }
}

/// Lightweight identity token that changes whenever
/// [curatedListThumbnailFilterProvider] rebuilds, letting long-lived caches
/// invalidate on policy changes without retaining filter closures or retired
/// [VideosRepository] instances.
final curatedListThumbnailPolicyTokenProvider = Provider<Object>((ref) {
  ref.watch(curatedListThumbnailFilterProvider);
  return Object();
});

final _approvedListThumbnailsProvider = Provider<_ApprovedListThumbnails>((
  ref,
) {
  ref.watch(communityContentLabelServiceProvider.notifier);
  return _ApprovedListThumbnails();
});

/// My Lists and its pickers keep image URLs without their videos. Remember
/// enough about the current previews to ignore unrelated warning lookups. If
/// they have accumulated more than the label cache's capacity, fall back to
/// invalidating on a warning update so an older, still-visible URL can be
/// retired.
class _ApprovedListThumbnails {
  static const int _capacity =
      CommunityContentWarningConstants.labelCacheMaxVideos;
  final _videos = <String, VideoEvent>{};
  var _overflow = false;

  void record(VideoEvent video) {
    if (_videos.length >= _capacity && !_videos.containsKey(video.id)) {
      _overflow = true;
      return;
    }
    _videos[video.id] = video;
  }

  bool retireWhen(bool Function(VideoEvent video) warns) {
    if (!_overflow && !_videos.values.any(warns)) return false;
    _videos.clear();
    _overflow = false;
    return true;
  }
}

/// Refreshes the local lists whose consumers only carry image URLs.
/// Mounted video covers manage their own warnings without resetting galleries.
final curatedListThumbnailRefreshProvider = Provider<Object?>((ref) {
  final enabled = ref.watch(
    isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
  );
  return enabled ? ref.watch(_listThumbnailWarningTokenProvider) : null;
});

final _listThumbnailWarningTokenProvider =
    NotifierProvider<_ListThumbnailWarningToken, Object>(
      _ListThumbnailWarningToken.new,
    );

class _ListThumbnailWarningToken extends Notifier<Object> {
  Timer? _expiry;
  DateTime? _expiresAt;

  @override
  Object build() {
    final approved = ref.watch(_approvedListThumbnailsProvider);
    ref.onDispose(_cancelExpiry);
    ref.listen(communityContentLabelServiceProvider, (_, labels) {
      if (approved.retireWhen(
        (video) => labels.warnLabelsFor(video).isNotEmpty,
      )) {
        refresh();
      }
    });
    return Object();
  }

  void record(VideoEvent video, Duration validity) {
    ref.read(_approvedListThumbnailsProvider).record(video);
    final expiresAt = clock.now().add(validity);
    final currentExpiry = _expiresAt;
    if (currentExpiry != null && !expiresAt.isBefore(currentExpiry)) return;

    _cancelExpiry();
    _expiresAt = expiresAt;
    _expiry = Timer(validity, () {
      _expiry = null;
      _expiresAt = null;
      refresh();
    });
  }

  void refresh() => state = Object();

  void _cancelExpiry() {
    _expiry?.cancel();
    _expiry = null;
    _expiresAt = null;
  }
}

/// Shared preview policy for My Lists and public list search.
///
/// A retired callback fails closed. The stable curated-list repository reads
/// this provider at each check, while thumbnail consumers watch it to clear
/// displayed previews and restart pending hydration on policy changes.
@Riverpod(keepAlive: true)
CuratedListVideoFilter curatedListThumbnailFilter(Ref ref) {
  ref.watch(currentAuthStateProvider);
  ref.watch(blocklistVersionProvider);
  ref.watch(contentFilterVersionProvider);
  ref.watch(divineHostFilterVersionProvider);
  ref.watch(videoProvenanceFilterVersionProvider);
  ref.watch(adultContentVerificationVersionProvider);
  ref.watch(videoDeletionVersionProvider);
  final videoService = ref.watch(videoEventServiceProvider);
  final videos = ref.watch(videosRepositoryProvider);
  var disposed = false;
  ref.onDispose(() => disposed = true);
  return (video) {
    if (disposed || videoService.shouldHideVideo(video)) return true;
    // Feed shape controls feed discovery, not the videos inside an opened list.
    // Reuse every safety gate while matching that list's permitted previews.
    final permitted = videos.applyContentPreferences(
      [video],
      includeFeedShape: false,
    );
    // Cards carry plain URLs and cannot show the playback warning overlay.
    return permitted.isEmpty || permitted.single.warnLabels.isNotEmpty;
  };
}

/// Settles persisted preview policy before consumers start metadata hydration.
///
/// Verification initialization notifies the current policy after retiring
/// legacy keys. Await the services' memoized futures so that notification can
/// retire a pending pass before it sends a duplicate metadata request.
@Riverpod(keepAlive: true)
Future<void> curatedListThumbnailPolicyInitialized(Ref ref) async {
  final age = ref.watch(ageVerificationServiceProvider);
  final content = ref.watch(contentFilterServiceProvider);
  await Future.wait([age.initialized, content.initialized]);
}

/// Applies a service snapshot without retaining a retired account's rows.
///
/// Policy changes keep this repository alive. A real account/client boundary
/// can replace its dependencies before the service provider finishes
/// rebuilding. Both immediate replay and loading/error transitions must exclude
/// a retired service's cached data.
@visibleForTesting
void syncCuratedListRepositoryBridge(
  CuratedListRepository repository,
  CuratedListService? service, {
  required String? viewerPubkey,
  required bool isDataReady,
}) {
  final current = service != null && service.isCurrentSession ? service : null;
  repository
    ..setSubscribedLists(
      current == null ? const [] : subscribedListsForHomeBridge(current),
      isComplete:
          isDataReady &&
          current != null &&
          hasCompleteSubscriptionSnapshotForHomeBridge(current),
    )
    ..setOwnLists(
      current == null
          ? const []
          : ownListsForSearchBridge(current, viewerPubkey: viewerPubkey),
    );
}

@visibleForTesting
List<CuratedList> subscribedListsForHomeBridge(CuratedListService service) =>
    service.isCurrentSession
    ? service.subscribedLists
          .where(_hasFullCuratedListAuthor)
          .toList(growable: false)
    : const [];

bool _hasFullCuratedListAuthor(CuratedList list) =>
    list.pubkey != null && _curatedListAuthor.hasMatch(list.pubkey!);

final _curatedListAuthor = RegExp(r'^[0-9a-fA-F]{64}$');

/// Whether Home may make final decisions about saved subscription identities.
///
/// Initialization validates the local cache, not the presence of every followed
/// relay copy. Missing copies, unreadable metadata and retired sessions must
/// remain incomplete even when some cached rows can already be displayed.
@visibleForTesting
bool hasCompleteSubscriptionSnapshotForHomeBridge(
  CuratedListService service,
) {
  if (!service.isCurrentSession ||
      !service.isInitialized ||
      service.initializationError != null ||
      !service.hasLoadedSubscriptionIds) {
    return false;
  }

  final subscribed = service.subscribedLists;
  // Unattributed followed cache rows remain available in the service, but
  // cannot establish a canonical Home coordinate or a final empty snapshot.
  if (subscribed.any((list) => !_hasFullCuratedListAuthor(list))) return false;
  final exactIds = {for (final list in subscribed) list.authorScopedId};
  for (final id in service.subscribedListIds) {
    if (exactIds.contains(id)) continue;
    if (_curatedListCoordinatePrefix.hasMatch(id)) return false;

    // The service's legacy lookup intentionally prefers an owned list. That
    // preference cannot establish uniqueness for migrating Home's selection.
    final matches = service.lists.where((list) => list.id == id).toList();
    final identities = {for (final list in matches) list.authorScopedId};
    if (identities.length != 1 || !exactIds.contains(identities.single)) {
      return false;
    }
  }
  return true;
}

final _curatedListCoordinatePrefix = RegExp('^[0-9a-fA-F]{64}:');

/// The viewer's own lists, which the search matches alongside the subscribed
/// ones; `subscribedLists` never holds them.
///
/// The repository keys lists by author, and a list created before the account
/// had a pubkey carries none, so it would sit beside its own relay copy
/// instead of replacing it. Every own list leaves here under [viewerPubkey].
@visibleForTesting
List<CuratedList> ownListsForSearchBridge(
  CuratedListService service, {
  required String? viewerPubkey,
}) => [
  if (service.isCurrentSession)
    for (final list in service.myLists)
      if (list.pubkey == null && viewerPubkey != null)
        list.copyWith(pubkey: viewerPubkey)
      else
        list,
];

/// Provider for HashtagRepository instance.
///
/// Creates a HashtagRepository for searching hashtags via the Funnelcake API.
@riverpod
HashtagRepository hashtagRepository(Ref ref) {
  final funnelcakeClient = ref.watch(funnelcakeApiClientProvider);
  final hashtagService = ref.watch(hashtagServiceProvider);
  final topHashtags = ref.watch(topHashtagsServiceProvider);

  // Ensure static hashtags are loaded before any local search callback runs.
  // loadTopHashtags is idempotent and no-ops if already loaded.
  runProviderDetached(
    topHashtags.loadTopHashtags(),
    'load top hashtags',
    logName: 'HashtagRepository',
  );

  return HashtagRepository(
    funnelcakeApiClient: funnelcakeClient,
    localSearch: (query, limit) {
      final results = <String>[];

      void addMatches(Iterable<String> matches) {
        for (final hashtag in matches) {
          if (results.contains(hashtag)) continue;
          results.add(hashtag);
          if (results.length >= limit) break;
        }
      }

      addMatches(hashtagService.searchHashtags(query));
      if (results.length < limit) {
        addMatches(topHashtags.searchHashtags(query, limit: limit));
      }

      return results;
    },
  );
}

/// Provider for CategoriesRepository instance.
///
/// Keep-alive so the categories cache survives tab and screen transitions.
@Riverpod(keepAlive: true)
CategoriesRepository categoriesRepository(Ref ref) {
  final funnelcakeClient = ref.watch(funnelcakeApiClientProvider);
  final contentFilters = ref.watch(contentFilterServiceProvider);
  var labels = ref.read(moderationLabelServiceProvider);
  return CategoriesRepository(
    funnelcakeApiClient: funnelcakeClient,
    blockFilter: createBlockedAuthorFilter(ref),
    // Applied on every page and snapshot read, so it follows the viewer's
    // current preferences without rebuilding the repository's caches. A new
    // Nostr client replaces the label service, so that is read each time too:
    // an open gallery keeps the repository it started with.
    contentFilter: (video) {
      if (ref.mounted) labels = ref.read(moderationLabelServiceProvider);
      return createContentPreferenceApplier(
        contentFilters,
        moderationLabelService: labels,
        viewerPubkey: () =>
            ref.mounted ? ref.read(nostrSessionProvider).signedInPubkey : null,
      )(video);
    },
  );
}

/// Provider for ProfileRepository instance
///
/// Creates a ProfileRepository for managing user profiles (Kind 0 metadata).
///
/// Returns `null` until `nostrSessionProvider` reports
/// `isReadyForActiveClient` — a keyed [NostrClient] for the active identity,
/// not merely `AuthState.authenticated`. A signed-in user whose signer is
/// still warming up gets `null` here, so callers must null-check. Reads that
/// only need a pubkey should take [profileReadRepositoryProvider] instead,
/// which is available one phase earlier.
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
/// - FunnelcakeApiClient for fast REST-based profile search
@Riverpod(keepAlive: true)
ProfileRepository? profileRepository(Ref ref) {
  // Return null until the signer-backed NostrClient is ready for the active
  // identity. This prevents races where auth state is authenticated before the
  // client has rebuilt with the new keys.
  if (!ref.watch(nostrSessionProvider).isReadyForActiveClient) {
    return null;
  }

  return _buildProfileRepository(ref);
}

/// Read-only profile access gated on **identity-known** (a pubkey is
/// available) rather than the full `nostrReady` relay-connect settle.
///
/// Everything reachable through [ProfileReader] is signer-free: it either
/// reads Drift directly or performs a network read without signing. Fresh
/// profile reads may fall back to relays, but none requires relay readiness.
/// Gating these reads behind `nostrReady` left
/// the follower/following/video counts stuck on "—" for the ~4s relay-connect
/// window at cold start (#5863), and what replaced the signed-in user's own
/// name and avatar with a generated placeholder for that same window (#6423).
/// This provider hands over the repository as soon as the identity is known.
///
/// **The return type is the security boundary.** The identity-known phase
/// carries a pubkey but no client, so signing there is unsafe even though
/// Drift reads are not. [ProfileReader] cannot express `saveProfileEvent`,
/// `claimUsername` or `drivePendingSave`, so a consumer of this provider
/// cannot publish by accident. Everything that signs must keep using
/// [profileRepository] — today that is `MonetizationLinksSettingsCubit`,
/// `ProfileEditorBloc`, and `profileSaveRetryService`.
///
/// It does NOT warm the Kind-0 cache — that side effect belongs to the
/// relay-backed [profileRepository].
@Riverpod(keepAlive: true)
ProfileReader? profileReadRepository(Ref ref) {
  final identityPubkey = ref.watch(
    nostrSessionProvider.select((readiness) {
      if (readiness.phase == NostrSessionPhase.identityKnown ||
          readiness.phase == NostrSessionPhase.nostrReady) {
        return readiness.pubkey;
      }
      return null;
    }),
  );
  if (identityPubkey == null || identityPubkey.isEmpty) {
    return null;
  }

  return _buildProfileRepository(ref);
}

/// Reads whether a creator lets others remix a video: the video's current
/// answer from the server, and the account-wide block from their fresh kind 0.
///
/// Built on [profileReadRepository] because the check only reads: it needs a
/// known identity, not a signer. Null until then, and callers treat a missing
/// repository as consent they could not read.
@Riverpod(keepAlive: true)
RemixConsentRepository? remixConsentRepository(Ref ref) {
  final reader = ref.watch(profileReadRepositoryProvider);
  if (reader == null) return null;
  final nostrClient = ref.watch(nostrServiceProvider);
  return RemixConsentRepository(
    profileRepository: reader,
    // Read at use, not watched: it rebuilds on every content-filter change,
    // which would reset a remix that is being checked or imported.
    readVideoReusePolicy: (video) =>
        ref.read(videosRepositoryProvider).refreshAudioReusePolicy(video),
    // The same default relay a remix-setting save must reach.
    defaultRelayUrl: nostrClient.defaultRelayUrl,
    connectedRelayUrls: () => nostrClient.connectedRelays,
  );
}

/// Shared construction for [profileRepository] and [profileReadRepository].
ProfileRepository _buildProfileRepository(Ref ref) {
  final nostrClient = ref.watch(nostrServiceProvider);
  final userProfilesDao = ref.watch(databaseProvider).userProfilesDao;
  final funnelcakeClient = ref.watch(funnelcakeApiClientProvider);

  final env = ref.watch(currentEnvironmentProvider);

  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);

  final engine = ref.watch(contentPolicyEngineProvider);
  bool blockFilter(String pubkey) {
    final decision = engine.evaluate(
      PolicyInput(pubkey: pubkey),
      blocklistRepository.currentState,
    );
    return decision is Block;
  }

  final repo = ProfileRepository(
    nostrClient: nostrClient,
    userProfilesDao: userProfilesDao,
    profileStatsDao: ref.watch(databaseProvider).profileStatsDao,
    // Durable pending-save slot for the offline-tolerant username save (#3161).
    pendingProfileSavesDao: ref.watch(databaseProvider).pendingProfileSavesDao,
    // NIP-39 identity-claims source cache (#3936).
    identityEventsDao: ref.watch(databaseProvider).identityEventsDao,
    // Durable NIP-62 vanish markers, so a deleted account stays evicted
    // across restarts.
    vanishedProfilesDao: ref.watch(databaseProvider).vanishedProfilesDao,
    // One in-memory mirror for both repositories built here (#12329).
    vanishedPubkeys: ref.watch(vanishedPubkeysMirrorProvider),
    // Not closed on dispose, matching the previous `Client()`: this repository
    // is rebuilt on every auth flip, and closing the old instance's client
    // would abort an in-flight username claim mid-flow.
    httpClient: ref.watch(instrumentedHttpClientFactoryProvider)(),
    funnelcakeApiClient: funnelcakeClient,
    profileApiCache: ref.watch(profileApiCacheProvider),
    indexerRelays: env.indexerRelays,
    nameServerBaseUrl: env.nameServerBaseUrl,
    // Keycast keys its username namespace on the request Host, so the
    // availability probe must name the same tenant the app signs in against.
    keycastNip05Url: ref.watch(oauthConfigProvider).nip05Url,
    profileSearchFilter: (query, profiles) =>
        SearchUtils.searchProfiles(query, profiles, limit: 50),
    localProfileSearch: (query, limit) =>
        userProfilesDao.searchProfilesByIdentity(query, limit: limit),
    blockFilter: blockFilter,
  );

  // Every construction of the repository needs this: the write-path guards in
  // cacheProfile depend on this set, and a relay Kind 0 can resurrect an
  // evicted account on any instance.
  unawaited(repo.loadVanishedPubkeys());
  // Prime the vanish source before DM surfaces mount, so the synchronous
  // derived value does not sample it during its initial AsyncLoading state.
  // This one line is what orders the vanish signal ahead of
  // profileIdentityResolvingProvider; nothing in the graph couples them.
  // Pinned by test/providers/repository_providers_test.dart.
  ref.listen(vanishedProfilePubkeysProvider, (_, _) {});

  return repo;
}

/// Curation Service - manages NIP-51 video curation sets
@Riverpod(keepAlive: true)
CurationRepository curationRepository(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final videoEventService = ref.watch(videoEventServiceProvider);
  final likesRepository = ref.watch(likesRepositoryProvider);
  final authService = ref.watch(authServiceProvider);

  return CurationRepository(
    nostrService: nostrService,
    videoEventCache: videoEventService,
    likesRepository: likesRepository,
    signer: authService.requireIdentity,
    divineTeamPubkeys: AppConstants.divineTeamPubkeys,
  );
}

/// Keeps cache writes serialized while auth/relay changes replace services.
final curatedListCacheWriteCoordinatorProvider =
    Provider<CuratedListCacheWriteCoordinator>(
      (ref) => CuratedListSessionCoordinator.forPreferences(
        ref.watch(sharedPreferencesProvider),
      ).writes,
    );

/// A failed initialization surfaces at once, so the retry the viewer drives is
/// reachable. Riverpod's default retries an `Exception` ten times with backoff,
/// and while it does the state is loading that carries the error.
Duration? _noAutomaticRetry(int retryCount, Object error) => null;

/// Lists state notifier - manages curated lists state
@Riverpod(retry: _noAutomaticRetry)
class CuratedListsState extends _$CuratedListsState {
  CuratedListService? _service;

  CuratedListService? get service => _service;

  @override
  Future<List<CuratedList>> build() async {
    final nostrService = ref.watch(nostrServiceProvider);
    final authService = ref.watch(authServiceProvider);
    final prefs = ref.watch(sharedPreferencesProvider);

    // An incoming container can build before its first frame commits account
    // activation. Replace that fenced service when AuthService assigns the
    // terminal receipt; the auth enum itself may already be authenticated.
    // The event only triggers reconstruction. The new service must still
    // obtain and verify its own current receipt.
    ref.watch(currentAccountActivationReceiptProvider);

    final providerRef = ref;
    final service = CuratedListService(
      draftArchive: SecureCuratedListDraftArchive(
        ref.watch(flutterSecureStorageProvider),
      ),
      defaultSignedIntentStore: CuratedDefaultSignedIntentStore(
        ref.watch(databaseProvider).personalEventsDao,
      ),
      nostrService: nostrService,
      authService: authService,
      prefs: prefs,
      cacheWriteCoordinator: ref.watch(
        curatedListCacheWriteCoordinatorProvider,
      ),
      // Read when a save needs it, not watched: the repository listens to
      // this provider, so watching it here would be a cycle.
      forgetCachedSeries: (seriesCoordinate) async {
        if (!providerRef.mounted) return;
        await providerRef
            .read(curatedListRepositoryProvider)
            .forgetSeries(seriesCoordinate);
      },
    );
    _service = service;
    void onServiceChanged() {
      if (!providerRef.mounted || !identical(_service, service)) return;
      state = AsyncValue.data(service.lists);
    }

    providerRef.onDispose(() {
      service.removeListener(onServiceChanged);
      service.dispose();
    });

    // Load the local list cache and start background relay synchronization.
    await service.initialize();
    if (!providerRef.mounted ||
        !identical(_service, service) ||
        !service.isCurrentSession) {
      return [];
    }
    final initializationError = service.initializationError;
    if (initializationError != null) {
      Error.throwWithStackTrace(
        initializationError,
        service.initializationStackTrace ?? StackTrace.current,
      );
    }
    service.addListener(onServiceChanged);
    return service.lists;
  }
}

/// Name of the Hive box used for caching NIP-51 kind 30000 people lists.
const String _peopleListsBoxName = HiveBoxNames.peopleLists;

/// Repository for NIP-51 kind 30000 people lists.
///
/// Wires the shared [NostrClient] (via [nostrServiceProvider]) into a
/// [PeopleListsRepositoryImpl] backed by a [LocalPeopleListsCache] that opens
/// a lazily-created `hive_ce` box named [_peopleListsBoxName]. The repository
/// itself has no Flutter dependencies; this provider owns all UI glue.
@Riverpod(keepAlive: true)
PeopleListsRepository peopleListsRepository(Ref ref) {
  final nostrClient = ref.watch(nostrServiceProvider);
  final cache = LocalPeopleListsCache(
    openBox: () => HiveBoxOpener.open<dynamic>(_peopleListsBoxName),
  );

  final excludedDTags = AppConfig.publicPeopleListExcludedDTags;
  if (excludedDTags == null) {
    Log.warning(
      'Public people-list discovery policy is missing or invalid; '
      'release builds must supply DIVINE_PUBLIC_PEOPLE_LIST_EXCLUDED_D_TAGS',
      name: 'peopleListsRepository',
      category: LogCategory.system,
    );
  }

  return PeopleListsRepositoryImpl(
    additionalExcludedPublicDTags: excludedDTags ?? const {},
    nostrClient: nostrClient,
    cache: cache,
    followedListsStore: ref.watch(followedPeopleListsStoreProvider),
    followedListsWriteCoordinator: ref.watch(
      followedPeopleListsWriteCoordinatorProvider,
    ),
    blockFilter: createBlockedAuthorFilter(ref),
    funnelcakeApiClient: ref.watch(funnelcakeApiClientProvider),
    discoveryRelayUrls: [ref.watch(currentEnvironmentProvider).relayUrl],
  );
}

/// Successive [PeopleListsRepository] instances, for the app-shell
/// `PeopleListsBloc` that is constructed once and can never re-read
/// [peopleListsRepositoryProvider] itself (#6480).
///
/// [peopleListsRepositoryProvider] is `keepAlive` but **not identity-stable**:
/// it watches [nostrServiceProvider], which disposes its [NostrClient] and
/// builds a new one on every identity change. A repository bound to the
/// disposed client is not merely stale — `queryEvents` returns an empty list
/// and `publishEvent` returns `PublishFailed`, so `syncOwner` silently stops
/// pulling the new owner's lists and every mutation fails.
final Provider<Stream<PeopleListsRepository>>
peopleListsRepositoryIdentityStreamProvider =
    identityStreamOf<PeopleListsRepository>(peopleListsRepositoryProvider);

/// Repository for the reserved kind 30000 `d=notify` subscription list.
///
/// Owns which creators the signed-in user gets new-post notifications about
/// ("bells"). Kept separate from [peopleListsRepository] so the app-managed
/// list is never reachable from list-editing UI.
///
/// Long-lived so the in-memory subscription snapshot and its mutation queue
/// survive navigation — a per-route instance would re-read the list on every
/// profile visit and lose in-flight publishes.
@Riverpod(keepAlive: true)
NotifySubscriptionsRepository notifySubscriptionsRepository(Ref ref) {
  final repository = NotifySubscriptionsRepositoryImpl(
    nostrClient: ref.watch(nostrServiceProvider),
  );
  ref.onDispose(repository.dispose);
  return repository;
}

/// Keeps the app-managed new-post list in sync with the signed-in user's
/// confirmed follow changes, independent of which route initiated them.
final ProviderListenable<NotifySubscriptionsUnfollowCleanup?>
notifySubscriptionsUnfollowCleanupProvider = Provider.autoDispose((ref) {
  // The cleanup unsubscribes by publishing, so it waits for a ready signer.
  // The client's own key cache fills without notifying anyone (#8321).
  final ownerPubkey = ref.watch(
    nostrSessionProvider.select(
      (session) => session.isReadyForActiveClient ? session.pubkey : null,
    ),
  );
  if (ownerPubkey == null || ownerPubkey.isEmpty) return null;

  final cleanup = NotifySubscriptionsUnfollowCleanup(
    followRepository: ref.watch(followRepositoryProvider),
    notifySubscriptionsRepository: ref.watch(
      notifySubscriptionsRepositoryProvider,
    ),
    ownerPubkey: ownerPubkey,
  );
  runProviderDetached(
    cleanup.start(),
    'reconcile new-post subscriptions with follows',
    logName: 'NotifySubscriptionsUnfollowCleanup',
  );
  ref.onDispose(
    () => runProviderDetached(
      cleanup.dispose(),
      'dispose new-post subscription cleanup listener',
      logName: 'NotifySubscriptionsUnfollowCleanup',
    ),
  );
  return cleanup;
});

/// Bookmark service for NIP-51 bookmarks.
///
/// Long-lived so both consumers share one instance. Each repository owns a
/// private operation queue, and the #7598 guard that serializes a relay read
/// against a publish only covers operations passing through the same one.
/// Under `autoDispose` neither consumer registered a listener, so the element
/// was torn down after every read and the next read built a second repository
/// — with a second queue, over the one unscoped `global_bookmarks` key
/// (#7596).
///
/// `keepAlive` does not strand the instance across an account switch: this
/// watches [nostrServiceProvider], which reassigns its state per identity,
/// and `NostrClient` has no `==`, so the element is always invalidated.
///
/// Synchronous because every dependency is: the `async` it carried out of the
/// #6969 extraction awaited nothing, and only forced both consumers to hold a
/// `Future` they could not read at build time.
///
/// The videos repository is read when a lookup runs rather than watched: it
/// rebuilds on every content-filter change, and watching it would rebuild this
/// repository with it.
@Riverpod(keepAlive: true)
BookmarksRepository bookmarksRepository(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final authService = ref.watch(authServiceProvider);
  final prefs = ref.watch(sharedPreferencesProvider);

  final repository = BookmarksRepository(
    nostrClient: nostrService,
    signer: BookmarkSignerAdapter(authService),
    prefs: prefs,
    resolveVideoAddresses: (eventIds) =>
        lookUpVideoAddresses(ref.read(videosRepositoryProvider), eventIds),
  );
  ref.onDispose(repository.dispose);
  return repository;
}

/// Pinned profile videos (NIP-51 kind 10001 with kind-34236 `a` tags).
///
/// Long-lived so the revision a mutation just got accepted survives the
/// profile grid unmounting: the fullscreen feed builds its own
/// `ProfileFeedCubit` a moment later and reads through the same instance.
@Riverpod(keepAlive: true)
ProfilePinsRepository profilePinsRepository(Ref ref) {
  return ProfilePinsRepository(
    nostrClient: ref.watch(nostrServiceProvider),
    signer: ProfilePinsSignerAdapter(ref.watch(authServiceProvider)),
  );
}

// =============================================================================
// DM REPOSITORY
// =============================================================================

/// Provider for NIP-17 DM repository.
///
/// Creates a [DmRepository] that handles receiving, decrypting, persisting,
/// and sending encrypted direct messages. Works with any [NostrSigner]
/// (local keys, Keycast RPC, Amber, etc.).
///
/// Sets auth credentials eagerly so read/send operations work immediately,
/// then starts the gift-wrap subscription so DMs are ingested for the whole
/// authenticated session — not just while [InboxPage] is mounted (#2931).
///
/// Cold-start cost is bounded by two existing mechanisms that landed with
/// the original lazy-inbox work (#2766):
/// - The `(newestWireSyncedAt ?? newestSyncedAt) - 2d` filter in
///   [DmRepository.startListening] limits the relay backlog to recent events
///   on every open after the first.
/// - Decryption is offloaded to a background isolate via
///   `dm_decryption_worker.dart`, keeping the UI thread responsive.
///
/// Uses `keepAlive: true` because the repository must survive transient
/// dependency rebuilds (e.g. `nostrSessionProvider` readiness changes,
/// `nostrServiceProvider` auth-state changes).
///
/// Non-nullable: the repository works without keys at construction time.
/// Read operations return cached/empty data; write operations check keys.
@Riverpod(keepAlive: true)
DmReactionsRepository dmReactionsRepository(Ref ref) {
  final db = ref.watch(databaseProvider);
  final repository = DmReactionsRepository(
    reactionsDao: db.dmReactionsDao,
    conversationsDao: db.conversationsDao,
    directMessagesDao: db.directMessagesDao,
    isDmRecipientHidden: ref
        .watch(contentBlocklistRepositoryProvider)
        .isHiddenFromDmsForAccount,
    errorReporter: (error, stackTrace, {required site}) {
      unawaited(
        ref
            .read(crashReportingServiceProvider)
            .recordError(
              error,
              stackTrace,
              reason: 'DmReactionsRepository.$site',
            ),
      );
    },
  );
  ref.onDispose(repository.clearCredentials);

  final nostrService = ref.watch(nostrServiceProvider);
  final session = ref.watch(nostrSessionProvider);
  final publicKey = session.pubkey;
  // A dependency rebuild publishes a replacement client before it
  // initializes, while the session still holds the previous ready client.
  if (!session.isReadyForActiveClient ||
      !identical(session.client, nostrService) ||
      publicKey == null) {
    repository.clearCredentials();
    return repository;
  }

  repository.setCredentials(
    userPubkey: publicKey,
    messageService: NIP17MessageService(
      signer: nostrService.signer,
      senderPublicKey: publicKey,
      nostrService: nostrService,
      sendPolicy: ref.read(dmSendPolicyProvider),
      isOffline: dmSendConnectivityIsOffline,
    ),
  );
  return repository;
}

/// Provider for [FeedTuningRepository] — publishes swipe "more/less like this"
/// feed-tuning signals.
///
/// Watches only [nostrServiceProvider] (a stable, keepAlive client). The
/// repository reads `publicKey` live at publish time, so it stays correct
/// across auth/signer changes without rebuilding — no `ValueKey` guard is
/// needed at the consumer (rule exception: genuinely stable + reads live
/// state).
@Riverpod(keepAlive: true)
FeedTuningRepository feedTuningRepository(Ref ref) {
  return FeedTuningRepository(
    nostrClient: ref.watch(nostrServiceProvider),
    errorReporter: (error, stackTrace, {required site}) {
      unawaited(
        ref
            .read(crashReportingServiceProvider)
            .recordError(
              error,
              stackTrace,
              reason: 'FeedTuningRepository.$site',
            ),
      );
    },
  );
}

List<String> _cachedFollowingPubkeysForAccount(
  SharedPreferences prefs,
  String owner,
) {
  final cached = prefs.getString(FollowingCacheRecord.storageKey(owner));
  if (cached == null) return const [];
  try {
    return FollowingCacheRecord.decode(cached).pubkeys;
  } on Object {
    return const [];
  }
}

/// Private DM push tickets, shared by the DM repository, which attaches,
/// stores and revokes them, and the push-preference publisher, which registers
/// their hashes.
///
/// The block and mute source is the account's own DM-hidden set: it is `null`
/// until the active account's lists are loaded, which keeps issuance and
/// registration closed until then. Other people's lists do not remove a
/// ticket. Following is known only for the signed-in account once its follow
/// list loaded; before that nothing is revoked for an unfollow. A ticket is
/// issued only while `FeatureFlag.dmPushTicketIssuance` is on, DM alerts are
/// on and the account is not a confirmed protected minor. Handoffs read the same follow list, newest follow first,
/// and whether each followed account follows back.
final Provider<DmPushTickets> dmPushTicketsProvider = Provider<DmPushTickets>((
  ref,
) {
  final db = ref.watch(databaseProvider);
  // keepAlive and built only from SharedPreferences.
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);
  final publishBaseUrl = ref.watch(
    currentEnvironmentProvider.select((env) => env.eventPublishBaseUrl),
  );
  bool isSignedIn(String owner) => _isSignedInAs(ref, owner);

  return DmPushTickets(
    restricted: (owner) =>
        !isSignedIn(owner) || ref.read(isDmRestrictedProvider),
    captureIssuanceConsent: (owner) {
      if (!isSignedIn(owner)) return () => false;
      final prefs = ref.read(notificationPreferencesServiceProvider);
      final revision = prefs.dmTicketConsentRevision;
      return () =>
          _dmTicketIssuanceEnabled(ref, owner, publishBaseUrl) &&
          identical(prefs, ref.read(notificationPreferencesServiceProvider)) &&
          prefs.dmTicketConsentRevision == revision &&
          prefs.dmTicketConsentCurrent(owner);
    },
    notifyUrl: Uri.parse('$publishBaseUrl$dmNotifyPath'),
    dao: db.dmPushTicketsDao,
    conversationsDao: db.conversationsDao,
    outgoingDmsDao: db.outgoingDmsDao,
    hiddenRevocationsManaged: true,
    hiddenRevision: () => blocklist.dmHiddenRevision,
    hiddenPeers: (owner) => blocklist
        .dmHiddenPubkeysForAccount(owner)
        ?.map((key) => key.toLowerCase())
        .toSet(),
    hiddenChanges: blocklist.stateStream,
    // Issuing and handing over read the loaded list as it stands.
    follows: (owner, peer) {
      if (!isSignedIn(owner)) return null;
      final follows = ref.read(followRepositoryProvider);
      if (!follows.isInitialized) return null;
      return follows.followingPubkeys.any((key) => key.toLowerCase() == peer);
    },
    // Revoking for an absence reads it only once a relay settled it and no
    // follow or unfollow of the account's own is in flight: an absence from a
    // truncated or optimistic list would revoke a ticket for good on every
    // device. Unknown until then, and the check waits. A committed unfollow
    // revokes without asking (see _watchPushTickets).
    settledFollows: (owner, peer) {
      if (!isSignedIn(owner)) return null;
      final follows = ref.read(followRepositoryProvider);
      if (!_isSettledFollowList(follows)) return null;
      return follows.followingPubkeys.any((key) => key.toLowerCase() == peer);
    },
    followedPeers: (owner) {
      if (!isSignedIn(owner)) return null;
      final follows = ref.read(followRepositoryProvider);
      if (!follows.isInitialized) return null;
      // A follow is appended, so the newest is last.
      return [
        for (final key in follows.followingPubkeys.reversed)
          (
            pubkey: key.toLowerCase(),
            mutual: follows.relationshipTo(key) == FollowRelationship.mutual,
          ),
      ];
    },
    mayIssue: (owner) =>
        _mayIssueDmPushTickets(ref, owner, publishBaseUrl: publishBaseUrl),
  );
});

/// Whether [owner] is the account signed in now; `false` once [ref] is
/// disposed.
bool _isSignedInAs(Ref ref, String owner) =>
    ref.mounted &&
    ref.read(nostrSessionProvider).signedInPubkey?.toLowerCase() == owner;

bool _dmTicketIssuanceEnabled(Ref ref, String owner, String publishBaseUrl) {
  if (!_isSignedInAs(ref, owner)) return false;
  final flags = ref.read(featureFlagServiceProvider);
  return flags.isLoaded &&
      flags.isEnabled(FeatureFlag.dmPushTicketIssuance) &&
      !ref.read(isDmRestrictedProvider) &&
      ref.read(currentEnvironmentProvider).eventPublishBaseUrl ==
          publishBaseUrl;
}

/// Whether [owner] may issue DM push tickets now: signed in, the issuance
/// switch loaded and on, not a confirmed protected minor, DM alerts on, and
/// the environment still the one whose endpoint [publishBaseUrl] names.
Future<bool> _mayIssueDmPushTickets(
  Ref ref,
  String owner, {
  required String publishBaseUrl,
}) async {
  // The kill switch: off, no ticket is issued or attached to a message.
  // Not loaded yet counts as off; a ticket can go with the next message.
  if (!_dmTicketIssuanceEnabled(ref, owner, publishBaseUrl)) return false;
  final preferences = await ref
      .read(notificationPreferencesServiceProvider)
      .loadPreferences();
  return preferences.directMessagesEnabled &&
      _dmTicketIssuanceEnabled(ref, owner, publishBaseUrl);
}

/// Whether [follows]'s list is evidence enough to revoke a ticket for an
/// account missing from it: loaded, settled by a relay (its kind 3, or a
/// conclusive answer that there is none) rather than only by local or REST
/// caches that may be truncated, and with no edit of the user's own still in
/// flight or queued offline that may roll back.
bool _isSettledFollowList(FollowRepository follows) =>
    follows.isInitialized &&
    follows.isFollowingSettledByRelay &&
    !follows.hasPendingContactListChange;

/// Destination whose drained hash feed and publication history belong together.
final dmTicketRegistrationScopeProvider = Provider<DmTicketRegistrationScope>(
  (ref) => ref.watch(
    currentEnvironmentProvider.select(
      (env) => (
        relayUrl: env.relayUrl,
        notifyUrl: Uri.parse('${env.eventPublishBaseUrl}$dmNotifyPath')
            .toString(),
        pushServicePubkey: env.pushServicePubkey,
      ),
    ),
  ),
);

/// The DM push-ticket state of the account the DM repository serves, from
/// the moment its initial DM history drain completes, for the push-preference
/// publisher. Fed by [dmRepository], so reading it never builds a repository.
///
/// Replays the latest value: the publisher is created lazily, possibly after
/// the repository emitted, and the state stream only emits again on a change.
final Provider<BehaviorSubject<DmTicketFeed>> dmTicketHashFeedProvider =
    Provider<BehaviorSubject<DmTicketFeed>>((
      ref,
    ) {
      ref.watch(dmTicketRegistrationScopeProvider);
      final feed = BehaviorSubject<DmTicketFeed>();
      ref.onDispose(feed.close);
      return feed;
    });

/// What the DM repository asks the app before it adds the typing marker or
/// reads typing signals (#11817).
///
/// Sharing is read from the stored choice of the account the repository
/// names, and counts only while [dmTypingAvailableProvider] holds, both at the
/// moment of use. That and restriction are read through the container, as
/// the notify wiring does, so a rebuild never leaves them reading a retired
/// Ref.
final dmTypingPolicyProvider = Provider<DmTypingPolicy>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final container = ref.container;
  return DmTypingPolicy(
    sharesTyping: (owner) =>
        DmTypingPreferenceService.isShared(prefs, owner) &&
        container.read(dmTypingAvailableProvider),
    isOfficialAccount: (pubkey) =>
        isModerationAccount(pubkey) ||
        kPinnedOfficialAccounts.any(
          (account) => pubkeysEqual(account.pubkeyHex, pubkey),
        ),
    isRestricted: () => container.read(isDmRestrictedProvider),
  );
});

@Riverpod(keepAlive: true)
DmRepository dmRepository(Ref ref) {
  final nostrService = ref.watch(nostrServiceProvider);
  final session = ref.watch(nostrSessionProvider);
  final db = ref.watch(databaseProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  final accountWrites = ref.watch(accountStateWriteBarrierProvider);
  final reactionsRepository = ref.watch(dmReactionsRepositoryProvider);

  // Advertise the environment's stable DM relay (same source as the
  // kind-10002 bootstrap), not the volatile connected-relay getter. #4974.
  final dmInboxRelayUrl = ref.read(currentEnvironmentProvider).relayUrl;
  // Read, not watched: the service is keepAlive and stable, and the switch is
  // sampled per rumor, so a flag flip applies without rebuilding this
  // repository.
  final featureFlagService = ref.read(featureFlagServiceProvider);
  // keepAlive and built only from SharedPreferences, so this instance
  // outlives every DM repository and a replay never reads a disposed Ref.
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);
  // Off until the relay's notify endpoint is live: with the flag off, or for
  // a protected minor, no proof is signed, no ticket is read and no request
  // is sent.
  final container = ref.container;
  final notifyClient = DmNotifyHttpClient();
  ref.onDispose(notifyClient.close);

  final repository = DmRepository(
    nostrClient: nostrService,
    pushTickets: ref.watch(dmPushTicketsProvider),
    notify: dmNotifyConfigFor(
      environment: ref.read(currentEnvironmentProvider),
      client: notifyClient,
      isFlagOn: () => featureFlagService.isEnabled(FeatureFlag.dmPushNotify),
      isFlagLoaded: () => featureFlagService.isLoaded,
      // Read through the container, as rsvpRepositoryProvider does: an
      // instance a rebuild replaced can still be asked by work in flight.
      isRestricted: () => container.read(isDmRestrictedProvider),
    ),
    notifyRequestsDao: db.dmNotifyRequestsDao,
    typingPolicy: ref.watch(dmTypingPolicyProvider),
    watchTypingActive: () => container.read(dmTypingAppActiveStreamProvider),
    // Sampled per request, so a flag flip applies without rebuilding this
    // repository. A signer that cannot sign yet is not asked: a restored
    // session without one logs the account's public key when asked to seal.
    isTypingSendEnabled: () =>
        featureFlagService.isEnabled(FeatureFlag.dmTypingSend) &&
        container.read(authServiceProvider).canPublishNostrWritesNow,
    // Only the Divine relay gives a typing wrap to the person it is for.
    typingRelayAllowlist: {dmInboxRelayUrl},
    // Off until other NIP-17 clients are checked to ignore the hidden
    // handoff rumor. Unknown until the flags load, so queued handoffs wait
    // rather than being dropped as switched off.
    ticketHandoffsEnabled: () => featureFlagService.isLoaded
        ? featureFlagService.isEnabled(FeatureFlag.dmPushTicketHandoff)
        : null,
    isShareRecipientHidden: blocklist.shouldFilterFromFeeds,
    isDmRecipientHidden: blocklist.isHiddenFromDmsForAccount,
    directMessagesDao: db.directMessagesDao,
    conversationsDao: db.conversationsDao,
    outgoingDmsDao: db.outgoingDmsDao,
    pendingGiftWrapsDao: db.pendingGiftWrapsDao,
    processedGiftWrapsDao: db.processedGiftWrapsDao,
    watchWrapAudience: (owner) {
      final blocks = ref.read(contentBlocklistRepositoryProvider);
      final follows = ref.read(followRepositoryProvider);
      if (!follows.isInitialized) {
        unawaited(follows.initialize());
      }
      final initialFollowing =
          follows.isInitialized || follows.followingPubkeys.isNotEmpty
          ? follows.followingPubkeys
          : _cachedFollowingPubkeysForAccount(prefs, owner);
      return Rx.combineLatest2(
        blocks.stateStream.startWith(blocks.currentState),
        follows.followingStream.startWith(initialFollowing),
        (_, following) {
          final hidden = blocks.dmHiddenPubkeysForAccount(owner);
          // A readiness rebuild can retire this repository while a foreground
          // lookup still needs the current account's audience, so read the
          // session through the container rather than the retired Ref.
          final container = ref.container;
          if (hidden == null ||
              !container.exists(nostrSessionProvider) ||
              container.read(nostrSessionProvider).signedInPubkey != owner) {
            return null;
          }
          return (
            hidden: hidden.map((key) => key.toLowerCase()).toSet(),
            followed: following.map((key) => key.toLowerCase()).toSet(),
            supportPubkey: kModerationPubkeyHex,
          );
        },
      );
    },
    removedConversationsDao: db.removedConversationsDao,
    removedMessageIdsDao: db.removedMessageIdsDao,
    syncState: DmSyncState(prefs),
    onReadOwnerCreated: accountWrites.register,
    accountStateRepository: ref.watch(accountDmStateProvider),
    reactionsRepository: reactionsRepository,
    // Identity is sufficient to scope local storage. Signing, publishing, and
    // relay work remain gated below on the stronger nostrReady contract.
    // Tearing down deliberately drops the owner so no new local operation can
    // race the account-switch cleanup under the departing identity.
    userPubkey:
        session.phase == NostrSessionPhase.identityKnown ||
            session.phase == NostrSessionPhase.nostrReady
        ? session.pubkey
        : null,
    // The single chokepoint for "this thread may not be deleted". Both the
    // message-request cubit and the inbox long-press reach removal through
    // this repository, so putting the policy here is what stops a caller
    // inheriting nothing (#8391). Current AND retired keys, matching #8302.
    removalPolicy: isModerationAccount,
    // TODO(#8269): Remove with the groupMessages flag. A room someone else
    // starts reaches the group surfaces that still assume the user picked its
    // members, so receiving one ships behind the same flag as starting one.
    receivesPeerRooms: () =>
        featureFlagService.isEnabled(FeatureFlag.groupMessages),
    dmInboxRelayUrl: dmInboxRelayUrl,
    dmInboxTaggedRelays: IndexerRelayConfig.dmInboxTaggedRelays,
    dmInboxDiscoveryRelays: IndexerRelayConfig.dmInboxDiscoveryRelays,
    dmInboxLookupRelays: IndexerRelayConfig.dmInboxLookupRelays,
    // Stamped on every queued DM, so a retry after an environment switch
    // never resends it on the other environment's relays (#10148).
    environment: ref
        .watch(currentEnvironmentProvider.select((env) => env.environment))
        .name,
    errorReporter: (error, stackTrace, {required site}) {
      unawaited(
        ref
            .read(crashReportingServiceProvider)
            .recordError(error, stackTrace, reason: 'DmRepository.$site'),
      );
    },
  );

  final ticketOwner = repository.userPubkey.toLowerCase();
  if (ticketOwner.isNotEmpty) {
    _watchPushTickets(
      ref,
      owner: ticketOwner,
      repository: repository,
      tickets: ref.read(dmPushTicketsProvider),
      blocklist: blocklist,
    );
  }

  ref.onDispose(() {
    runProviderDetached(
      repository.closeLocalReadState(),
      'close DM read state',
      logName: 'DmRepository',
    );
    runProviderDetached(
      repository.stopListening(),
      'stop DM repository',
      logName: 'DmRepository',
    );
  });

  // Hand the reactions repository this repository's kind-10050 resolver so a
  // gift-wrapped reaction routes to the recipient's advertised DM inbox rather
  // than the default pool (#7321). The DETAILED resolver, not the flattening
  // one: the reactions repository also reports delivery, and a default-pool OK
  // on an inbox it could not read must stay pending rather than read as sent
  // (#8443). Injected downward because the dependency edge already runs this
  // way — this provider watches `dmReactionsRepositoryProvider` above, so
  // reading it back from there would close a Riverpod cycle.
  //
  // The reaction retry provider also watches this provider explicitly, making
  // this wiring complete before its fire-immediately sweep can run.
  reactionsRepository
    ..setDmInboxRelayResolver(repository.resolveDmInboxRelaysDetailed)
    // The sender's own copy of a reaction goes where their message copies
    // go: the pool UNION their own kind-10050 inbox (#8446).
    ..setSelfWrapRelayResolver(repository.resolveSelfWrapTargetRelays);

  // Set credentials and open the gift-wrap subscription as soon as the
  // signer is ready. The subscription is auth-session-scoped (not inbox-
  // scoped) so DMs are ingested even when the user never visits /inbox.
  // See docs/plans/2026-04-05-dm-scaling-fix-design.md and #2931.
  final publicKey = session.pubkey;
  // The session can still name the previous ready client after a dependency
  // rebuild has published an uninitialized replacement.
  if (session.isReadyForActiveClient &&
      identical(session.client, nostrService) &&
      publicKey != null) {
    final signer = nostrService.signer;
    final messageService = NIP17MessageService(
      signer: signer,
      senderPublicKey: publicKey,
      nostrService: nostrService,
      sendPolicy: ref.read(dmSendPolicyProvider),
      isOffline: dmSendConnectivityIsOffline,
    );

    repository.setCredentials(
      userPubkey: publicKey,
      signer: signer,
      messageService: messageService,
    );
    // Open the gift-wrap subscription for the whole authenticated
    // session. Bounded by
    // `since: (newestWireSyncedAt ?? newestSyncedAt) - 2d` and isolate
    // decrypt so cold start stays cheap regardless of lifetime DM count.
    unawaited(repository.startListening());
    // Self-advertise the user's NIP-17 kind-10050 DM inbox relay list when
    // absent, so compliant senders deliver where divine reads. Recorded only
    // once the advertised relay serves it, so it retries until that relay
    // does — never blocks login. See #4974, #8433.
    unawaited(repository.ensureDmRelayListPublished());
  }

  return repository;
}

// =============================================================================
// COMMENTS REPOSITORY
// =============================================================================

/// Provider for CommentsRepository instance
///
/// Creates a CommentsRepository for managing comments on events.
/// Viewing comments works without authentication.
/// Posting comments requires authentication (handled by AuthService in BLoC).
///
/// Uses:
/// - NostrClient from nostrServiceProvider (for relay communication)
@Riverpod(keepAlive: true)
CommentsRepository commentsRepository(Ref ref) {
  final nostrClient = ref.watch(nostrServiceProvider);
  final funnelcakeClient = ref.watch(funnelcakeApiClientProvider);
  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
  final authService = ref.watch(authServiceProvider);

  final repository = CommentsRepository(
    nostrClient: nostrClient,
    funnelcakeApiClient: funnelcakeClient,
    blockFilter: commentBlockFilter(
      // Read per comment. A replaced repository's Ref can no longer read the
      // session, but an open comments surface may still filter through it,
      // so it falls back to the auth service's live identity.
      viewerPubkey: () => ref.mounted
          ? ref.read(nostrSessionProvider).signedInPubkey
          : authService.currentPublicKeyHex,
      blocklistRepository: blocklistRepository,
      engine: ref.watch(contentPolicyEngineProvider),
    ),
  );
  ref.onDispose(repository.clearCommentCountCache);
  return repository;
}

/// The comments filter: drops the authors [engine] blocks for the signed-in
/// account [viewerPubkey] returns, except that account's own blocks on its
/// own video, see [isOwnBlockOnOwnVideo]. A `null` viewer has no own video.
BlockedCommentFilter commentBlockFilter({
  required String? Function() viewerPubkey,
  required ContentBlocklistRepository blocklistRepository,
  required ContentPolicyEngine engine,
}) => (pubkey, {rootAuthorPubkey}) {
  if (isOwnBlockOnOwnVideo(
    authorPubkey: pubkey,
    rootAuthorPubkey: rootAuthorPubkey,
    viewerPubkey: viewerPubkey() ?? '',
    blocklistRepository: blocklistRepository,
  )) {
    // On their own video the owner's block is comment moderation: the
    // comment stays, hidden by default, so they can review and restore it.
    // The other account's policy still applies independently.
    return blocklistRepository.currentState.isBlockedBy(pubkey);
  }
  final decision = engine.evaluate(
    PolicyInput(pubkey: pubkey),
    blocklistRepository.currentState,
  );
  return decision is Block;
};

/// Whether [viewerPubkey] owns the video and has blocked [authorPubkey].
///
/// Such a comment is the owner's own moderation, so the comments surfaces
/// keep it, hidden by default, instead of dropping it like other blocks.
/// [rootAuthorPubkey] must come from the video coordinate, not from the
/// comment, which its author writes.
bool isOwnBlockOnOwnVideo({
  required String authorPubkey,
  required String? rootAuthorPubkey,
  required String viewerPubkey,
  required ContentBlocklistRepository blocklistRepository,
}) =>
    viewerPubkey.isNotEmpty &&
    rootAuthorPubkey == viewerPubkey &&
    blocklistRepository
        .blockedPubkeysForAccount(viewerPubkey)
        .contains(authorPubkey);

/// Provider for [CommentModerationRepository]: the moderation video owners
/// publish for the comments on their videos (NIP-78 kind 30078).
@Riverpod(keepAlive: true)
CommentModerationRepository commentModerationRepository(Ref ref) =>
    CommentModerationRepository(
      nostrClient: ref.watch(nostrServiceProvider),
      latestEvents: ref.watch(latestAddressableEventsProvider),
    );

/// Dormant until an explicit challenge flow requests it. No Explore/global
/// discovery route is enabled, and no unshipped API DTO is consumed.
final challengeAppSessionProvider = FutureProvider<ChallengeAppSession?>((
  ref,
) async {
  final readiness = ref.watch(nostrSessionProvider);
  final auth = ref.watch(authServiceProvider);
  final owner = readiness.pubkey;
  final client = readiness.client;
  if (!readiness.isReadyForActiveClient || owner == null || client == null) {
    return null;
  }
  final receipt = auth.committedAccountActivationReceipt;
  if (receipt == null || receipt.ownerPubkey != owner || !receipt.isCurrent) {
    return null;
  }
  var active = true;
  String? currentOwner() =>
      active &&
          receipt.isCurrent &&
          identical(receipt, auth.committedAccountActivationReceipt) &&
          auth.canPublishNostrWritesNow
      ? auth.currentPublicKeyHex
      : null;
  final db = ref.watch(databaseProvider);
  final writes = ref.watch(accountStateWriteBarrierProvider);
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);
  final engine = ref.watch(contentPolicyEngineProvider);
  final filters = ref.watch(contentFilterServiceProvider);
  final labels = ref.watch(moderationLabelServiceProvider);
  final videos = ref.watch(videoEventServiceProvider);
  final moderation = ref.watch(videoModerationStatusServiceProvider);
  Future<SqliteChallengeStore>? opening;
  final close = writes.register(owner, () async {
    active = false;
    try {
      await (await opening)?.retire();
    } on Object {
      /* An aborted open has no writer. */
    }
  });
  ref.onDispose(() {
    active = false;
    unawaited(close());
  });
  final deletions = await ref.watch(contentDeletionServiceProvider.future);
  if (currentOwner() != owner) return null;
  opening = SqliteChallengeStore.open(
    dao: db.challengeRecordsDao,
    owner: owner,
    currentOwner: currentOwner,
  );
  final store = await opening;
  if (!active) {
    await store.retire();
    return null;
  }
  final hideVideo = createNsfwFilter(
    filters,
    moderationLabelService: labels,
    viewerPubkey: () => auth.currentPublicKeyHex,
  );
  bool sourceAllowed(challenge.NostrEvent event) {
    if (!active ||
        currentOwner() != owner ||
        !filters.isInitialized ||
        !deletions.isInitialized ||
        blocklist.currentState.currentUserPubkey != owner) {
      return false;
    }
    if (engine.evaluate(
          PolicyInput(
            pubkey: event.pubkey,
            kind: event.kind,
            content: event.content,
            tags: event.tags,
          ),
          blocklist.currentState,
        ) is! Allow ||
        deletions.hasBeenDeleted(event.id)) {
      return false;
    }
    if (ChallengeVideoPolicy.isVideo(event)) {
      final video = VideoEvent.fromNostrEvent(
        nostr.Event.fromJson(event.toJson()),
      );
      return !videos.isVideoEventKnownDeleted(video) && !hideVideo(video);
    }
    return true;
  }

  final policy = ChallengeVideoPolicy(
    client: client,
    moderation: moderation,
    checkOwner: store.checkLive,
    sourceAllowed: sourceAllowed,
  );
  return ChallengeAppSession(
    store: store,
    auth: auth,
    nostr: client,
    isVisible: policy.isVisible,
    currentVideoId: policy.currentVideoId,
    refreshVideo: policy.refresh,
    canPublish: (review) =>
        active &&
        currentOwner() == owner &&
        ref.read(accountEnforcementStatusProvider).value?.isEnforced == false &&
        engine.canTarget(review.definition.pubkey, blocklist.currentState),
  );
});

/// Feeds [owner]'s ticket state to the push-preference publisher once its
/// history drained, and revokes tickets on the transitions that end a contact's
/// eligibility: a block or mute, and a committed unfollow of someone the
/// account never messaged. Conversation removal is handled by the repository
/// itself. From the same point on it hands tickets over to existing contacts
/// and followed accounts, again whenever the follow list, the DM alert
/// preference, the feature flags or the protected-minor status change, and
/// revokes a handed-over ticket when its contact leaves the follow list and
/// no longer qualifies another way.
///
/// Nothing else but a DM screen starts that first drain, so an account that
/// never opens one would register no ticket and hand none over. While the
/// account may issue tickets (the issuance switch and DM alerts on, not a
/// protected minor), the first drain is started here, once, and that is
/// checked again whenever one of them changes.
void _watchPushTickets(
  Ref ref, {
  required String owner,
  required DmRepository repository,
  required DmPushTickets tickets,
  required ContentBlocklistRepository blocklist,
}) {
  // A failing source is failed upkeep: the same guard decides what is
  // logged and what is reported.
  void onError(Object error, StackTrace stackTrace) => runProviderDetached(
    guardPushTicketUpkeep(Future<void>.error(error, stackTrace)),
    'watch DM push ticket sources',
    logName: 'DmRepository',
  );

  // The v42 upgrade's ticket backfill is best-effort; say when it was
  // skipped. Only its kind: a database error can quote a ticket.
  final backfillIssue = ref.read(databaseProvider).pushTicketBackfillIssue;
  if (backfillIssue != null) {
    Log.warning(
      'DM push tickets were not backfilled from stored messages: '
      '$backfillIssue',
      name: 'DmRepository',
      category: LogCategory.system,
    );
  }

  ProviderSubscription<FollowRepository>? followRepository;
  StreamSubscription<String>? following;
  StreamSubscription<List<String>>? followList;
  StreamSubscription<void>? followSettled;
  StreamSubscription<String>? followRollbacks;
  StreamSubscription<List<String>>? pendingTextSends;
  var disposed = false;
  // A new session never completes a count an earlier one started.
  tickets.resetUnfollowSweeps();

  void recheckDeferred() => runProviderDetached(
    guardPushTicketUpkeep(tickets.recheckDeferredRevocations(owner)),
    'recheck deferred DM push ticket revocations',
    logName: 'DmRepository',
  );

  final publishBaseUrl = ref
      .read(currentEnvironmentProvider)
      .eventPublishBaseUrl;
  var drainStarted = false;
  Future<void> startFirstDrain() async {
    if (drainStarted ||
        disposed ||
        repository.hasCompletedHistoryRecoveryBefore) {
      return;
    }
    if (!await _mayIssueDmPushTickets(
      ref,
      owner,
      publishBaseUrl: publishBaseUrl,
    )) {
      return;
    }
    // Without credentials a drain does nothing; the session's ready build
    // makes a repository that has them.
    if (drainStarted || disposed || !repository.isInitialized) return;
    drainStarted = true;
    runProviderDetached(
      repository.backfillHistoryIfNeeded(),
      'restore DM history to register push tickets',
      logName: 'DmRepository',
    );
  }

  // Anything that can reopen a closed handoff gate: a closed gate plans
  // nothing and sets no timer, so only these start the next run.
  final gates = StreamController<void>.broadcast();
  void openGate() {
    if (!gates.isClosed) gates.add(null);
    if (!drainStarted && !disposed) {
      runProviderDetached(
        startFirstDrain(),
        'start the first DM history drain',
        logName: 'DmRepository',
      );
    }
  }

  ProviderSubscription<bool>? restriction;
  ProviderSubscription<FeatureFlagService>? flagSource;
  FeatureFlagService? flags;
  ProviderSubscription<NotificationPreferencesService>? preferenceSource;
  StreamSubscription<void>? preferenceChanges;
  // Each source is listened to, not read, so a rebuilt service is followed
  // too, as the follow repository is below.
  void watchAccountGates() {
    if (restriction != null) return;
    restriction = ref.listen<bool>(isDmRestrictedProvider, (_, _) {
      openGate();
    });
    preferenceSource = ref.listen<NotificationPreferencesService>(
      notificationPreferencesServiceProvider,
      (_, service) {
        unawaited(preferenceChanges?.cancel());
        // Never null: it also covers writes to the legacy store, which the
        // account store's own change stream does not see.
        preferenceChanges = service.preferenceChanges.listen(
          (_) => openGate(),
          onError: onError,
        );
        openGate();
      },
      fireImmediately: true,
    );
  }

  // While the issuance switch is off no gate can open, so before the first
  // drain the account's own gates are only watched once it is on.
  void switchChanged() {
    final service = flags;
    if (service != null &&
        service.isLoaded &&
        service.isEnabled(FeatureFlag.dmPushTicketIssuance)) {
      watchAccountGates();
    }
    openGate();
  }

  void watchSwitch() {
    if (flagSource != null) return;
    flagSource = ref.listen<FeatureFlagService>(featureFlagServiceProvider, (
      _,
      service,
    ) {
      flags?.removeListener(switchChanged);
      flags = service..addListener(switchChanged);
      switchChanged();
    }, fireImmediately: true);
  }

  void watchGates() {
    watchSwitch();
    watchAccountGates();
  }

  // Unfollows are watched from the end of the initial history drain on: an
  // unfollow is only judged against the conversations that drain restores.
  // A committed unfollow revokes at once. A follow that rolled back, like a
  // removed conversation, revokes on one settled list: relay-proven, with no
  // edit of the user's own in flight or queued. Only the automatic sweep,
  // which nobody asked for, needs an account to be missing from two
  // different settled lists in a row.
  // The following list also shows optimistic edits and lists loaded from
  // caches that may be truncated, and a revocation cannot be undone.
  // A rebuilt follow repository is subscribed to again.
  void watchUnfollows() {
    if (followRepository != null || disposed) return;
    watchGates();
    pendingTextSends = ref
        .read(databaseProvider)
        .outgoingDmsDao
        .watchAllForOwner(owner)
        .map(
          (rows) => rows
              .where(DmPushTickets.isPendingTextSend)
              .map((row) => row.id)
              .toList(),
        )
        .distinct(listEquals)
        .listen((_) => recheckDeferred(), onError: onError);
    followRepository = ref.listen<FollowRepository>(followRepositoryProvider, (
      _,
      follows,
    ) {
      unawaited(following?.cancel());
      unawaited(followList?.cancel());
      unawaited(followSettled?.cancel());
      unawaited(followRollbacks?.cancel());
      // Started after the drain, like unfollows, so a contact is judged
      // against the restored conversations and its own handoff self-copies.
      // A list that settles without changing (a publish finishing, a relay
      // confirming) runs it again too.
      repository.startTicketHandoffs(
        owner,
        followChanges: Rx.merge<void>([
          follows.followingStream.map((_) {}),
          follows.settledChanges,
        ]),
        gateChanges: gates.stream,
      );
      // A follow that rolls back must not leave a stranger holding a ticket
      // a handoff gave them, and no committed unfollow fires for it. Only
      // settled lists count, and the sweep revokes on the second in a row.
      // A list that was skipped while unsettled is swept once it settles; a
      // settle that shows the list already swept counts for nothing.
      List<String>? lastSwept;
      void sweep() {
        if (!_isSettledFollowList(follows)) return;
        final list = follows.followingPubkeys;
        recheckDeferred();
        if (lastSwept != null && listEquals(lastSwept, list)) return;
        lastSwept = list;
        runProviderDetached(
          guardPushTicketUpkeep(tickets.sweepUnfollowedHandoffs(owner, list)),
          'revoke handed-over DM push tickets of accounts no longer followed',
          logName: 'DmRepository',
        );
      }

      followList = follows.followingStream.listen(
        (_) => sweep(),
        onError: onError,
      );
      followSettled = follows.settledChanges.listen(
        (_) => sweep(),
        onError: onError,
      );
      // A committed unfollow needs no list to confirm it: revoke at once.
      following = follows.confirmedUnfollowStream.listen((unfollowed) {
        runProviderDetached(
          guardPushTicketUpkeep(
            tickets.revokeUnlessQualified(
              owner,
              unfollowed.toLowerCase(),
              followed: false,
            ),
          ),
          "revoke an unfollowed contact's DM push ticket",
          logName: 'DmRepository',
        );
      }, onError: onError);
      // A follow that failed to publish was never a follow: withdraw what it
      // granted. Judged on the settled list like any absence, but the
      // rollback stands in for the second list, so the stranger does not
      // keep the ticket until the follow list next changes.
      followRollbacks = follows.rolledBackFollowStream.listen((rolledBack) {
        runProviderDetached(
          guardPushTicketUpkeep(
            tickets.revokeAfterFollowRollback(owner, rolledBack.toLowerCase()),
          ),
          'revoke the DM push ticket of a contact whose follow rolled back',
          logName: 'DmRepository',
        );
      }, onError: onError);
    }, fireImmediately: true);
  }

  // Before the first drain, the gates decide when to start it.
  if (!repository.hasCompletedHistoryRecoveryBefore) watchSwitch();

  final feed = ref.watch(dmTicketHashFeedProvider);
  final states =
      DmTicketRegistration.afterHistoryDrain(
        owner: owner,
        historyDrained: repository.historyRecoveryStream
            .map((_) => repository.hasCompletedHistoryRecoveryBefore)
            .startWith(repository.hasCompletedHistoryRecoveryBefore),
        states: tickets.watchState(owner),
      ).listen((update) {
        if (!feed.isClosed) feed.add(update);
        watchUnfollows();
      }, onError: onError);

  void revokeHidden() => runProviderDetached(
    guardPushTicketUpkeep(tickets.revokeHidden(owner)),
    'revoke hidden DM push tickets',
    logName: 'DmRepository',
  );
  revokeHidden();
  final hidden = blocklist.stateStream.listen((_) {
    revokeHidden();
    // A revocation deferred while the block list was unknown.
    recheckDeferred();
  }, onError: onError);

  ref.onDispose(() {
    disposed = true;
    unawaited(states.cancel());
    unawaited(hidden.cancel());
    followRepository?.close();
    unawaited(following?.cancel());
    unawaited(followList?.cancel());
    unawaited(followSettled?.cancel());
    unawaited(followRollbacks?.cancel());
    unawaited(pendingTextSends?.cancel());
    restriction?.close();
    flagSource?.close();
    flags?.removeListener(switchChanged);
    preferenceSource?.close();
    unawaited(preferenceChanges?.cancel());
    unawaited(gates.close());
  });
}

/// [upkeep] with any failure named by its type alone.
///
/// A ticket store failure is usually a database error, and a database error
/// quotes the statement's parameters: bare ticket values the log redaction
/// cannot recognise without their tag. So neither the error nor its message
/// may reach a log or a crash report. An operational failure is logged with
/// its stack trace and ends here. A programming error, as
/// [asReportableError] classifies it, is rethrown as a [StateError] naming
/// only its type, for the detached run awaiting this to log and report.
@visibleForTesting
Future<void> guardPushTicketUpkeep(Future<void> upkeep) async {
  try {
    await upkeep;
  } on Object catch (error, stackTrace) {
    final failure = 'DM push ticket upkeep failed: ${error.runtimeType}';
    // Only the verdict is used: the wrapper it returns holds the error.
    if (asReportableError(error, context: failure) != null) {
      Error.throwWithStackTrace(StateError(failure), stackTrace);
    }
    Log.warning(
      failure,
      name: 'DmRepository',
      category: LogCategory.system,
      stackTrace: stackTrace,
    );
  }
}
