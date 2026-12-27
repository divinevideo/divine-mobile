// ABOUTME: Content-moderation Riverpod providers split from app_providers.dart
// ABOUTME: Policy engine, host/age/content filters, NIP-32 labels, blocklist + sync bridge

import 'dart:async';

import 'package:comments_repository/comments_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:db_client/db_client.dart' show AppDatabase;
import 'package:dm_repository/dm_repository.dart' show DmRepository;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:nostr_sdk/nip59/dm_push_ticket_hash.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/listenable_provider_bridge.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:openvine/providers/relay_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:openvine/services/account_label_service.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/blocklist_content_filter.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/effective_content_labels.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/utils/open_vine_image_cache.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'moderation_providers.g.dart';

@Riverpod(keepAlive: true)
ContentPolicyEngine contentPolicyEngine(Ref ref) {
  return ContentPolicyEngine.defaultRules();
}

/// Whether the UI may offer interactions that target [pubkey] —
/// follow, DM, reply, mention, share-to, tag.
///
/// When this returns `false` the affordance must be *absent*: no disabled
/// state, no tooltip, no copy. Revealing why would violate the disclosure
/// invariant (the app never tells a user someone blocked or muted them).
///
/// Consults [ContentPolicyEngine.canTarget]: the affordance is hidden when
/// the target's published kind 30000 d=block or kind 10000 mute list names
/// the current user.
@riverpod
bool canTargetUser(Ref ref, String pubkey) {
  // Re-evaluate when any block/mute state changes.
  ref.watch(blocklistVersionProvider);
  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
  final engine = ref.watch(contentPolicyEngineProvider);
  return engine.canTarget(pubkey, blocklistRepository.currentState);
}

/// Divine-hosted-only filter preference service.
final divineHostFilterServiceProvider = Provider<DivineHostFilterService>((
  ref,
) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final service = DivineHostFilterService(
    prefs,
    accountPreferences: ref.watch(accountPreferenceStoreProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Rebuild trigger for consumers that need to react to Divine-host filter
/// preference changes.
final divineHostFilterVersionProvider =
    NotifierProvider<DivineHostFilterVersion, int>(DivineHostFilterVersion.new);

class DivineHostFilterVersion extends Notifier<int> {
  @override
  int build() {
    final service = ref.watch(divineHostFilterServiceProvider);
    listenForProviderLifetime(ref, service, increment);
    return 0;
  }

  void increment() => state++;
}

/// Capture-verified-only filter preference service.
///
/// Separate axis from [divineHostFilterServiceProvider]: hosting says who
/// can moderate the media, provenance says whether it traces to a camera.
final videoProvenanceFilterServiceProvider =
    Provider<VideoProvenanceFilterService>((ref) {
      final prefs = ref.watch(sharedPreferencesProvider);
      final service = VideoProvenanceFilterService(
        prefs,
        accountPreferences: ref.watch(accountPreferenceStoreProvider),
      );
      ref.onDispose(service.dispose);
      return service;
    });

/// Rebuild trigger for consumers that need to react to provenance-filter
/// preference changes.
final videoProvenanceFilterVersionProvider =
    NotifierProvider<VideoProvenanceFilterVersion, int>(
      VideoProvenanceFilterVersion.new,
    );

class VideoProvenanceFilterVersion extends Notifier<int> {
  @override
  int build() {
    final service = ref.watch(videoProvenanceFilterServiceProvider);
    listenForProviderLifetime(ref, service, increment);
    return 0;
  }

  void increment() => state++;
}

/// Increments whenever passive adult-media image auth must be invalidated.
final adultMediaAccessRevocationVersionProvider =
    NotifierProvider<AdultMediaAccessRevocationVersion, int>(
      AdultMediaAccessRevocationVersion.new,
    );

class AdultMediaAccessRevocationVersion extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state++;
}

/// Increments after 18+ verification loads or is saved, and whenever it changes
/// because the synced settings or the account's protected-minor status did.
final adultContentVerificationVersionProvider =
    NotifierProvider<AdultContentVerificationVersion, int>(
      AdultContentVerificationVersion.new,
    );

class AdultContentVerificationVersion extends Notifier<int> {
  @override
  int build() => 0;

  void increment() => state++;
}

/// Clears cached images for both access revocation and account cleanup.
final openVineImageCacheClearProvider = Provider<Future<void> Function()>(
  (ref) => clearOpenVineImageCache,
);

Future<void> _clearAdultMediaAccessCaches(Ref ref) async {
  try {
    await ref.read(openVineImageCacheClearProvider)();
  } finally {
    if (ref.mounted) {
      ref.read(adultMediaAccessRevocationVersionProvider.notifier).increment();
    }
  }
}

/// Age verification service for content creation restrictions
/// keepAlive preserves one coordinator and callback instance. Verification
/// values are read synchronously from preferences for the active account.
@Riverpod(keepAlive: true)
AgeVerificationService ageVerificationService(Ref ref) {
  final authService = ref.read(authServiceProvider);
  // An 18+ confirmation waits on the account's status, which this asks for
  // again while it is unknown, and on demand.
  final statusRetry = ref.watch(protectedMinorStatusRetryProvider);
  final service = AgeVerificationService(
    preferences: ref.watch(sharedPreferencesProvider),
    accountPreferences: ref.watch(accountPreferenceStoreProvider),
    isProtectedMinor: () => ref.read(isProtectedMinorProvider),
    hasProtectedMinorClearance: () => ref.read(protectedMinorClearanceProvider),
    askForAccountStatus: statusRetry.askNow,
    currentPubkeyHex: () => authService.currentPublicKeyHex,
    onAdultMediaAccessRevoked: () => _clearAdultMediaAccessCaches(ref),
    onAdultContentVerificationChanged: () {
      if (ref.mounted) {
        ref.read(adultContentVerificationVersionProvider.notifier).increment();
      }
    },
  );
  runProviderDetached(
    service.initialize(),
    'initialize age verification',
    logName: 'AgeVerificationService',
  );
  _listenForAccountStatus(ref, service.refreshEffectiveVerification);
  ref.onDispose(service.dispose);
  return service;
}

/// Calls [onChanged] when what is known about the account's protected-minor
/// status changes.
///
/// Uses the container's listener because these services are mostly read, not
/// watched, and a provider nobody watches does not drive its own `ref.listen`.
void _listenForAccountStatus(Ref ref, void Function() onChanged) {
  for (final provider in [
    isProtectedMinorProvider,
    protectedMinorClearanceProvider,
  ]) {
    final subscription = ref.container.listen<bool>(
      provider,
      (_, _) => onChanged(),
    );
    ref.onDispose(subscription.close);
  }
}

/// Content filter service for per-category Show/Warn/Hide preferences.
/// keepAlive ensures preferences persist and are consistent across the app.
@Riverpod(keepAlive: true)
ContentFilterService contentFilterService(Ref ref) {
  final ageVerificationService = ref.watch(ageVerificationServiceProvider);
  final service = ContentFilterService(
    ageVerificationService: ageVerificationService,
    accountPreferences: ref.watch(accountPreferenceStoreProvider),
    onAdultMediaAccessRevoked: () => _clearAdultMediaAccessCaches(ref),
  );
  runProviderDetached(
    service.initialize(),
    'initialize content filters',
    logName: 'ContentFilterService',
  );
  _listenForAccountStatus(ref, service.refreshAccountStatus);
  ref.onDispose(service.dispose);
  return service;
}

/// Tracks feed-filter preference changes. Feed providers watch this to rebuild
/// when the user changes a Show/Warn/Hide or video-shape setting.
final contentFilterVersionProvider =
    NotifierProvider<ContentFilterVersion, int>(ContentFilterVersion.new);

class ContentFilterVersion extends Notifier<int> {
  @override
  int build() {
    final service = ref.watch(contentFilterServiceProvider);
    final aspectRatioPreference = ref.watch(
      feedAspectRatioPreferenceServiceProvider,
    );
    listenForProviderLifetime(ref, service, increment);
    listenForProviderLifetime(ref, aspectRatioPreference, increment);
    return 0;
  }

  void increment() => state++;
}

/// Account label service for self-labeling content (NIP-32 Kind 1985).
@Riverpod(keepAlive: true)
AccountLabelService accountLabelService(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final nostrClient = ref.watch(nostrServiceProvider);
  final service = AccountLabelService(
    accountPreferences: ref.watch(accountPreferenceStoreProvider),
    authService: authService,
    nostrClient: nostrClient,
  );
  runProviderDetached(
    service.initialize(),
    'initialize account labels',
    logName: 'AccountLabelService',
  );
  ref.onDispose(service.dispose);
  return service;
}

/// Moderation label service for subscribing to Kind 1985 labeler events.
@Riverpod(keepAlive: true)
ModerationLabelService moderationLabelService(Ref ref) {
  final nostrClient = ref.watch(nostrServiceProvider);
  final authService = ref.watch(authServiceProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  final service = ModerationLabelService(
    accountPreferences: ref.watch(accountPreferenceStoreProvider),
    nostrClient: nostrClient,
    authService: authService,
    sharedPreferences: prefs,
    canQueryRelays: () {
      if (!ref.mounted) return false;
      final readiness = ref.read(nostrSessionProvider);
      return readiness.isReadyForActiveClient &&
          identical(readiness.client, nostrClient);
    },
  );

  StreamSubscription<List<String>>? followingSubscription;

  Future<void> startRelaySync(NostrSessionReadiness readiness) async {
    if (!readiness.isReadyForActiveClient ||
        !identical(readiness.client, nostrClient)) {
      return;
    }

    final followRepository = ref.read(followRepositoryProvider);
    await service.initialize();
    await service.syncFollowedLabelers(followRepository.followingPubkeys);
    followingSubscription ??= followRepository.followingStream.listen((
      pubkeys,
    ) {
      unawaited(service.syncFollowedLabelers(pubkeys));
    });
  }

  unawaited(startRelaySync(ref.read(nostrSessionProvider)));

  ref.listen<NostrSessionReadiness>(nostrSessionProvider, (_, next) {
    unawaited(startRelaySync(next));
  });

  ref.onDispose(() {
    unawaited(followingSubscription?.cancel());
    service.dispose();
  });
  return service;
}

/// What hiding [peers] from [owner]'s DMs does to the stored DM state: their
/// push tickets are revoked (#11842), and nothing queued in a 1:1 with them
/// reaches them afterwards. Messages keep only the sender's own copy owed,
/// reactions stop, removals still go out, and group sends are left to #10150
/// (#8353).
Future<void> applyDmPeersHidden(
  AppDatabase db, {
  required String owner,
  required Set<String> peers,
  required int? through,
  required Set<String> knownHashes,
}) async {
  await db.dmPushTicketsDao.hardRevokePeers(
    ownerPubkey: owner,
    peers: peers,
    through: through,
    knownHashes: knownHashes,
  );
  final conversations = {
    for (final peer in peers)
      DmRepository.computeConversationId([owner, peer]..sort()),
  };
  await db.outgoingDmsDao.withholdUndeliveredInConversations(
    ownerPubkey: owner,
    conversationIds: conversations,
  );
  await db.dmReactionsDao.blockUndeliveredInConversations(
    ownerPubkey: owner,
    conversationIds: conversations,
  );
}

/// Content blocklist service for filtering unwanted content from feeds
///
/// Injects SharedPreferences for local block persistence across restarts.
/// Nostr publishing (kind 10000 mute list, plus the legacy kind 30000
/// block list) is initialized via [syncBlockListsInBackground] during app
/// startup in main.dart.
///
/// keepAlive ensures the relay subscription created by
/// [syncBlockListsInBackground] survives widget rebuilds. Without it the
/// provider auto-disposes, the subscription is lost, and blocks restored
/// from the relay are never delivered to new instances.
@Riverpod(keepAlive: true)
ContentBlocklistRepository contentBlocklistRepository(Ref ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final db = ref.watch(databaseProvider);
  return ContentBlocklistRepository(
    prefs: prefs,
    knownIssuedHashes: (owner, peer) async => {
      for (final row in await db.dmPushTicketsDao.issuedTo(
        ownerPubkey: owner,
        peerPubkey: peer,
      ))
        dmPushTicketHash(row.ticket),
    },
    onDmPeersHidden: (owner, peers, through, knownHashes) => applyDmPeersHidden(
      db,
      owner: owner,
      peers: peers,
      through: through,
      knownHashes: knownHashes,
    ),
    onChanged: () {
      if (!ref.mounted) return;
      ref.read(blocklistVersionProvider.notifier).increment();
    },
  );
}

/// Version counter to trigger rebuilds when blocklist changes.
/// Widgets watching this will rebuild when block/unblock actions occur.
@riverpod
class BlocklistVersion extends _$BlocklistVersion {
  @override
  int build() => 0;

  void increment() => state++;
}

/// Device-local opt-ins. Resolve the badge repository only for accounts with
/// rules, and keep pending claimant reads outside the account erasure barrier.
final badgeClaimantRulesProvider = Provider<BadgeClaimantRules?>((ref) {
  final owner = ref.watch(nostrSessionProvider.select((s) => s.signedInPubkey));
  if (owner == null || owner.isEmpty) return null;
  final auth = ref.watch(authServiceProvider);
  final rules = BadgeClaimantRules(
    owner: owner,
    preferences: ref.watch(sharedPreferencesProvider),
    blocks: ref.watch(contentBlocklistRepositoryProvider),
    isCurrent: () =>
        ref.mounted &&
        auth.currentPublicKeyHex == owner &&
        ref.read(nostrSessionProvider).signedInPubkey == owner,
    loadClaimants: (badge) =>
        ref.read(badgeRepositoryProvider).loadClaimantPubkeys(badge),
  );
  final close = ref
      .read(accountStateWriteBarrierProvider)
      .register(owner, rules.close);
  ref.onDispose(
    () => runProviderDetached(
      close(),
      'close badge block rules',
      logName: 'BadgeClaimantRules',
    ),
  );
  return rules;
});

/// Bridge that starts blocklist sync when the Nostr session becomes ready.
///
/// Activated by `AppShellSideEffects`. It listens to [nostrSessionProvider] and
/// triggers [syncMuteListsInBackground] + [syncBlockListsInBackground]
/// the first time the signer-backed Nostr client is initialized. This covers:
/// - Already-authenticated startup (iOS keychain persists across reinstalls)
/// - Post-login authentication (Android wipes credentials on uninstall)
///
/// Both sync methods have internal guards (`_mutualMuteSyncStarted`,
/// `_blockListSyncStarted`) so duplicate calls are no-ops.
///
/// Refreshes the own mute list at startup, on foreground return, and on
/// relay reconnect. A settled read also flushes locally pending edits (#6750)
/// and then checks badges with automatic blocking for new claimants.
@Riverpod(keepAlive: true)
void blocklistSyncBridge(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);

  void refreshForReadySession() {
    if (!ref.mounted) return;
    final readiness = ref.read(nostrSessionProvider);
    if (readiness.isReadyForActiveClient &&
        authService.currentIdentity?.pubkey == readiness.pubkey) {
      runProviderDetached(
        blocklistRepository.refreshOwnMuteList().then((settled) {
          if (!settled || !ref.mounted) return;
          final current = ref.read(nostrSessionProvider);
          if (!current.isReadyForActiveClient ||
              current.pubkey != readiness.pubkey ||
              !identical(current.client, readiness.client)) {
            return;
          }
          final rules = ref.read(badgeClaimantRulesProvider);
          if (rules == null) return;
          runProviderDetached(
            rules.refresh(),
            'check badges for new claimants',
            logName: 'BadgeClaimantRules',
          );
        }),
        'refresh own mute list',
        logName: 'BlocklistSyncBridge',
      );
    }
  }

  Future<void> startSync(NostrSessionReadiness readiness) async {
    final pubkey = readiness.pubkey;
    final client = readiness.client;
    if (!readiness.isReadyForActiveClient || pubkey == null || client == null) {
      return;
    }

    if (authService.currentIdentity?.pubkey != pubkey) {
      return;
    }

    try {
      await Future.wait([
        blocklistRepository.syncMuteListsInBackground(client, pubkey),
        blocklistRepository.syncBlockListsInBackground(
          client,
          authService,
          pubkey,
        ),
      ]);
      refreshForReadySession();
      Log.info(
        '[BRIDGE] Block/mute list sync started',
        name: 'BlocklistSyncBridge',
        category: LogCategory.system,
      );
    } catch (e) {
      Log.warning(
        '[BRIDGE] Block/mute list sync failed (non-critical): $e',
        name: 'BlocklistSyncBridge',
        category: LogCategory.system,
      );
    }
  }

  // A switched-in account's session can already be ready here, and adopting
  // its identity bumps blocklistVersionProvider, which a provider must not do
  // while it builds (#11070). So the first sync starts after this build.
  runProviderDetached(
    Future<void>.microtask(() {
      if (!ref.mounted) return null;
      return startSync(ref.read(nostrSessionProvider));
    }),
    'start initial block/mute list sync',
    logName: 'BlocklistSyncBridge',
  );

  ref.listen<NostrSessionReadiness>(nostrSessionProvider, (_, next) {
    unawaited(startSync(next));
  });

  ref.listen<bool>(appForegroundProvider, (previous, next) {
    if (next && previous != true) {
      refreshForReadySession();
    }
  });

  final stopListeningForReconnect = ref
      .read(connectionStatusServiceProvider)
      .registerOnReconnectCallback(refreshForReadySession);
  ref.onDispose(stopListeningForReconnect);
}

/// Republishes the contact list when a block contradicts the published
/// follow list.
///
/// [FollowRepository] drops blocked accounts from the kind 3 it publishes,
/// but blocking never runs through follow/unfollow and nothing republishes
/// kind 3 on a schedule — so without a trigger the contradiction would sit
/// on relays until the user's next unrelated follow, possibly never (#6903).
/// These triggers cover it:
///
/// - a fresh block, via [ContentBlocklistRepository.changes];
/// - the follow list arriving, via `followingStream`. This is the one that
///   heals a block made before the list finished loading — a fresh install,
///   a new sign-in, a cleared cache — and settles contradictions that
///   predate this code.
/// - [FollowRepository.initialized], for the launch where the relay list
///   matches LocalStorage: the merge emits nothing then, so the two stream
///   triggers would both miss a contradiction that was already on disk;
/// - own mute-list reconciliation, which confirms cached blocks for publishing.
///
/// Every trigger is gated on [FollowRepository.isInitialized]. Until the
/// relay query lands, `followingStream` carries the LocalStorage snapshot,
/// and republishing from a derived source destroys the follows it is
/// missing — the #6109 class of loss, on the write side where no merge
/// guard can catch it.
///
/// Activated by `AppShellSideEffects`.
@Riverpod(keepAlive: true)
void blockedFollowReconciler(Ref ref) {
  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
  final followRepository = ref.watch(followRepositoryProvider);
  // Rebuilt per client, so `settled` starts empty for each session.
  ref.watch(nostrServiceProvider);

  // The account whose blocks may rewrite the follow list is the one the
  // ready signer publishes as, not the client's key cache, which is '' until
  // its key refresh and notifies nobody when it fills (#8321).
  String? signingPubkey(NostrSessionReadiness session) =>
      session.isReadyForActiveClient ? session.pubkey : null;

  // At most one republish per blocked pubkey per *current* block. divine-web
  // keeps whichever kind 3 carries more entries (divinevideo/divine-web#551),
  // so it can resurrect an entry we just dropped; unbounded, the two clients
  // would trade publishes for as long as both sessions are open. Cleared on
  // unblock so a later same-session re-block can drop the follow again after
  // an intervening publish re-included it.
  final settled = <String>{};
  String? lastReconciledOwner;
  var disposed = false;

  Future<void> reconcile() async {
    if (disposed || !followRepository.isInitialized) return;
    final owner = signingPubkey(ref.read(nostrSessionProvider));
    if (owner == null) return;

    final blocked = blocklistRepository.publishableBlockedPubkeysForAccount(
      owner,
    );
    if (blocked.isEmpty) return;

    final contradicting = followRepository.followingPubkeys
        .where(blocked.contains)
        .where((pubkey) => !settled.contains(pubkey))
        .toList();
    if (contradicting.isEmpty) return;

    settled.addAll(contradicting);
    try {
      await followRepository.republishContactList();
      Log.info(
        'Republished contact list without ${contradicting.length} '
        'blocked account(s)',
        name: 'BlockedFollowReconciler',
        category: LogCategory.system,
      );
    } catch (e) {
      // Let the next block or follow-list emission try again.
      settled.removeAll(contradicting);
      Log.warning(
        'Failed to republish contact list after a block: $e',
        name: 'BlockedFollowReconciler',
        category: LogCategory.system,
      );
    }
  }

  final subscriptions = <StreamSubscription<void>>[
    blocklistRepository.changes.listen((change) {
      if (change.op == BlocklistOp.unblocked) {
        settled.remove(change.pubkey);
        return;
      }
      if (change.op == BlocklistOp.blocked) {
        unawaited(reconcile());
      }
    }),
    // Replays its latest value, so an already-loaded list reconciles here
    // rather than needing a separate priming call.
    followRepository.followingStream.listen((_) => unawaited(reconcile())),
    // Reconcile once the own mute list confirms any cached blocks (#10812).
    blocklistRepository.stateStream.listen((_) {
      final owner = signingPubkey(ref.read(nostrSessionProvider));
      if (owner == null) {
        lastReconciledOwner = null;
        return;
      }
      if (blocklistRepository.hasReconciledOwnListForAccount(owner)) {
        if (lastReconciledOwner != owner) {
          lastReconciledOwner = owner;
          unawaited(reconcile());
        }
      } else if (lastReconciledOwner == owner) {
        lastReconciledOwner = null;
      }
    }),
  ];

  // A trigger that fired before the signer was ready found no owner; the
  // signer becoming ready is the next chance.
  ref.listen(nostrSessionProvider.select(signingPubkey), (_, owner) {
    if (owner != null) unawaited(reconcile());
  });

  if (followRepository.isInitialized) {
    unawaited(reconcile());
  } else {
    unawaited(followRepository.initialized.then((_) => reconcile()));
  }

  ref.onDispose(() {
    disposed = true;
    for (final subscription in subscriptions) {
      unawaited(subscription.cancel());
    }
  });
}

/// Prefix of the per-account preferences key holding the unblocks
/// [blockedCommenterReconcilerProvider] has not published yet.
const hiddenCommenterRemovalsPrefsPrefix = 'hidden_commenter_removals.';

/// Keeps the commenters an account auto-hides on its videos in step with its
/// blocks (#5044).
///
/// Blocking someone hides their comments on all of the blocker's videos for
/// every Divine viewer, through the per-account NIP-78 list of
/// [CommentModerationRepository]. A block adds them and a fresh unblock
/// removes them, as does an unblock the account's own mute list shows was
/// made on another device. Once the session can sign, blocks the list is
/// missing — made before it existed, or while it could not be published — are
/// added too, but only once the own mute list carries them or while they are
/// still waiting to publish here, so a block lifted elsewhere is not re-added
/// (#10812). An unblock that could not be published is kept per account and
/// removed at the next block, unblock, own mute list reconciliation, session
/// start or return to the app, also after a restart. Nothing else removes an
/// entry, so a device still loading its blocks never strips one another
/// device added.
///
/// Activated by `AppShellSideEffects`.
@Riverpod(keepAlive: true)
void blockedCommenterReconciler(Ref ref) {
  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
  final moderationRepository = ref.watch(commentModerationRepositoryProvider);
  final prefs = ref.watch(sharedPreferencesProvider);

  // Unblocks not yet published, per account. Kept on disk, or an unblock
  // that failed before a restart would hide the account for good.
  String pendingKey(String owner) =>
      '$hiddenCommenterRemovalsPrefsPrefix$owner';
  Set<String> pendingRemovalsOf(String owner) => {
    ...?prefs.getStringList(pendingKey(owner)),
  };
  void savePendingRemovals(String owner, Set<String> pending) {
    runProviderDetached(
      pending.isEmpty
          ? prefs.remove(pendingKey(owner))
          : prefs.setStringList(pendingKey(owner), pending.toList()),
      'save pending auto-hidden commenter removals',
      logName: 'BlockedCommenterReconciler',
    );
  }

  var queue = Future<void>.value();
  var scheduled = false;
  var disposed = false;

  Future<void> reconcile() async {
    if (disposed) return;
    final readiness = ref.read(nostrSessionProvider);
    final owner = readiness.pubkey;
    if (!readiness.isReadyForActiveClient || owner == null) return;

    final blocked = blocklistRepository.publishableBlockedPubkeysForAccount(
      owner,
    );
    final removals = pendingRemovalsOf(owner).difference(blocked);
    if (blocked.isEmpty && removals.isEmpty) return;
    try {
      await moderationRepository.updateAutoHiddenAuthors(
        add: blocked,
        remove: removals,
      );
      // Read again: an unblock may have been added during the publish.
      savePendingRemovals(owner, pendingRemovalsOf(owner).difference(removals));
    } on CommentModerationFailedException catch (e) {
      // The next block, unblock, session start or return to the app tries
      // again.
      Log.warning(
        'Failed to sync auto-hidden commenters: $e',
        name: 'BlockedCommenterReconciler',
        category: LogCategory.system,
      );
    }
  }

  // Coalesces a burst of changes, such as a block list arriving from relays,
  // into one read and at most one publish.
  void schedule() {
    if (scheduled || disposed) return;
    scheduled = true;
    final next = queue.then((_) {
      scheduled = false;
      return reconcile();
    });
    // The failure is reported below; the next reconcile still runs.
    queue = next.then((_) {}, onError: (Object _) {});
    runProviderDetached(
      next,
      'sync auto-hidden commenters',
      logName: 'BlockedCommenterReconciler',
    );
  }

  final subscription = blocklistRepository.changes.listen((change) {
    final owner = ref.read(nostrSessionProvider).pubkey;
    switch (change.op) {
      case BlocklistOp.blocked:
        if (owner != null) {
          savePendingRemovals(
            owner,
            pendingRemovalsOf(owner)..remove(change.pubkey),
          );
        }
        schedule();
      case BlocklistOp.unblocked:
        if (owner != null) {
          savePendingRemovals(
            owner,
            pendingRemovalsOf(owner)..add(change.pubkey),
          );
        }
        schedule();
      case BlocklistOp.muted ||
          BlocklistOp.unmuted ||
          BlocklistOp.mutedByUs ||
          BlocklistOp.unmutedByUs ||
          BlocklistOp.blockedUs ||
          BlocklistOp.unblockedUs:
        break;
    }
  });

  String? lastReconciledOwner;
  final stateSubscription = blocklistRepository.stateStream.listen((_) {
    final owner = ref.read(nostrSessionProvider).pubkey;
    if (owner == null) {
      lastReconciledOwner = null;
      return;
    }
    if (blocklistRepository.hasReconciledOwnListForAccount(owner)) {
      if (lastReconciledOwner != owner) {
        lastReconciledOwner = owner;
        schedule();
      }
    } else if (lastReconciledOwner == owner) {
      lastReconciledOwner = null;
    }
  });

  ref
    ..listen<NostrSessionReadiness>(nostrSessionProvider, (_, next) {
      if (next.isReadyForActiveClient) schedule();
    })
    // An unblock that failed offline is tried again when the app returns.
    ..listen<bool>(appForegroundProvider, (previous, next) {
      if (next && previous != true) schedule();
    });
  schedule();

  ref.onDispose(() {
    disposed = true;
    unawaited(subscription.cancel());
    unawaited(stateSubscription.cancel());
  });
}

/// Builds the blocked-author video filter backed by the content-policy
/// engine.
BlockedVideoFilter createBlockedAuthorFilter(Ref ref) {
  final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
  final engine = ref.watch(contentPolicyEngineProvider);
  return createPolicyEngineFilter(
    engine,
    () => blocklistRepository.currentState,
  );
}

/// Whether the content policy hides an account from the viewer, the check
/// comments use: the viewer blocked or muted it, or it blocked or muted the
/// viewer. A new filter on every block or mute change, so whatever is built
/// from it is built again.
final hiddenAuthorFilterProvider = Provider<BlockedVideoFilter>((ref) {
  ref.watch(blocklistVersionProvider);
  return createBlockedAuthorFilter(ref);
});

/// Effective content and moderation labels for [VideoEvent] playback badges.
///
/// Merges creator self-labels, trusted kind-1985 labeler labels, `#nsfw` /
/// `#adult` hashtags, warn labels, and server moderation labels without
/// requiring UI widgets to import the service layer directly.
final ProviderFamily<List<String>, VideoEvent>
effectiveVideoBadgeLabelsProvider = Provider.autoDispose
    .family<List<String>, VideoEvent>((ref, video) {
      final moderationLabelService = ref.watch(moderationLabelServiceProvider);
      final effective = resolveEffectiveContentLabels(
        video,
        moderationLabelService: moderationLabelService,
      );
      return <String>{
        ...effective,
        ...video.warnLabels,
        ...video.moderationLabels,
      }.toList();
    });
