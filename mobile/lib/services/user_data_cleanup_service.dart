// ABOUTME: Service to clear user-specific cached data when identity changes
// ABOUTME: Prevents data leakage between different Nostr accounts after reinstall

import 'dart:convert';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:badge_repository/badge_repository.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:creator_sync/creator_sync.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart'
    show SharedPreferencesRelayStorage;
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:notification_repository/notification_repository.dart';
import 'package:openvine/constants/terms_acceptance_keys.dart';
import 'package:openvine/features/appearance/repositories/appearance_repository.dart';
import 'package:openvine/features/confirmation/confirmation_access_providers.dart';
import 'package:openvine/features/creator_analytics/creator_week_repository.dart';
import 'package:openvine/features/creator_highlights/creator_highlights_repository.dart';
import 'package:openvine/features/hashtag_follows/data/shared_preferences_hashtag_subscription_store.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/models/known_account.dart';
import 'package:openvine/models/legacy_content_filter_preferences.dart';
import 'package:openvine/notifications/services/announcement_store.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:openvine/repositories/email_confirmation_repository.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';
import 'package:openvine/services/account_label_service.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/audio_sharing_preference_service.dart';
import 'package:openvine/services/auth/account_storage_exception.dart';
import 'package:openvine/services/auth/following_prefetch_marker.dart';
import 'package:openvine/services/auth/pending_account_cleanup.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/content_deletion_service.dart';
import 'package:openvine/services/content_reporting_service.dart';
import 'package:openvine/services/creation_prompt_store.dart';
import 'package:openvine/services/creator_sync/prefs_sync_state_store.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/curated_lists/curated_list_draft_archive.dart';
import 'package:openvine/services/curated_lists/curated_list_recovery_journal.dart';
import 'package:openvine/services/curated_lists/curated_list_recovery_storage.dart';
import 'package:openvine/services/curated_lists/curated_list_relay_evidence.dart';
import 'package:openvine/services/curated_lists/curated_list_session_coordinator.dart';
import 'package:openvine/services/curated_lists/prefs_curated_list_store.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:openvine/services/dm_video_blur_preference_service.dart';
import 'package:openvine/services/explore_tab_preference.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/find_people_dismissal_store.dart';
import 'package:openvine/services/language_preference_service.dart';
import 'package:openvine/services/locale_preference_service.dart';
import 'package:openvine/services/messages_preference_service.dart';
import 'package:openvine/services/minor_account_review_status_store.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:openvine/services/relay_discovery_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/services/series_start_nudge_store.dart';
import 'package:openvine/services/share_recents_store.dart';
import 'package:openvine/services/sound_library_service.dart';
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/services/subtitle_language_preference_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// Service to clean up user-specific data from SharedPreferences.
///
/// When a user reinstalls the app (without proper logout) and creates a new
/// identity, cached data from the previous user may persist. This service
/// detects identity changes and clears user-specific data to prevent
/// data leakage between accounts.
class UserDataCleanupService {
  UserDataCleanupService(
    this._prefs, {
    this.onAccountStateWritesStop,
    this.shareRecents,
    CuratedListDraftArchive? listDraftArchive,
  }) : _listDraftArchive = listDraftArchive,
       _listSessions = CuratedListSessionCoordinator.forPreferences(_prefs);

  final SharedPreferences _prefs;
  final ShareRecentsStore? shareRecents;
  final CuratedListDraftArchive? _listDraftArchive;
  final CuratedListSessionCoordinator _listSessions;

  /// Drains account-local journal writers before removing their durable data.
  /// The provider layer retains close operations even after provider disposal.
  final Future<void> Function(String owner)? onAccountStateWritesStop;

  /// Optional callback invoked during cleanup to clear user-specific
  /// database tables (DMs, conversations, notifications, per-user DAOs).
  /// Set by the provider layer which has access to DAOs.
  ///
  /// Parameters:
  /// - [userPubkey]: the signing-out user's pubkey for scoped deletion.
  /// - [deleteUserData]: when true, per-user DAO rows (drafts, clips,
  ///   uploads, reactions, reposts, pending actions) are deleted, and before
  ///   them the files that they and My Sounds name, if this device asked for
  ///   the deletion.
  ///   False on non-destructive sign-out (account switch) to preserve data.
  /// - [preserveActiveSession]: skips device-wide teardown while deleting a
  ///   different account from the device.
  /// - [forgetAccount]: the account's keys are being removed from this device,
  ///   so data kept for a returning account goes too.
  Future<void> Function({
    String? userPubkey,
    bool deleteUserData,
    bool preserveActiveSession,
    bool forgetAccount,
  })?
  onDatabaseCleanup;

  /// Clears the device-wide stores no pubkey scopes, for a plain sign-out
  /// whose [onDatabaseCleanup] failed before reaching them. Set by the
  /// provider layer.
  Future<void> Function()? onSharedStoresCleanup;

  /// Deletes only [owner]'s DM rows, for a plain sign-out whose cleanup is
  /// finished at a later sign-in. Set by the provider layer.
  Future<void> Function(String owner)? onDepartedAccountDmCleanup;

  /// Optional callback that deletes the DM conversations kept for returning
  /// accounts, except those owned by the given pubkeys, and returns how many
  /// it deleted. Set by the provider layer which has access to DAOs.
  Future<int> Function(Set<String> keepOwnerPubkeys)? onConversationSweep;

  /// Optional callback that deletes every DM row owned by an account outside
  /// the given pubkeys, and returns how many it deleted. After a plain switch
  /// those rows are the account's queued delete-for-everyone retractions
  /// (#9772). Its DM sync cursors went with the switch, so a later sign-in
  /// downloads its history again. Set by the provider layer.
  Future<int> Function(Set<String> keepOwnerPubkeys)? onDirectMessageSweep;

  /// Optional callback that deletes queued kind 22236 view events, except
  /// those owned by the given pubkeys, and returns how many it deleted. Only
  /// the owning account can sign them, so they are useless once the device
  /// no longer knows it (#10290). Set by the provider layer.
  Future<int> Function(Set<String> keepOwnerPubkeys)? onQueuedViewSweep;

  /// Optional callback that deletes the received video DMs kept on this
  /// device for every account except the given pubkeys, expires those past
  /// their 30 days in the folders of the accounts it keeps, and returns how
  /// many accounts' videos it deleted. Set by the provider layer.
  Future<int> Function(Set<String> keepOwnerPubkeys)? onKeptDmVideoSweep;

  /// Optional callback that deletes the DM push tickets of every account
  /// except the given pubkeys, and returns how many it deleted. A switch keeps
  /// an account's tickets for its return; once the device no longer knows the
  /// account nothing can present or register them. Set by the provider layer.
  Future<int> Function(Set<String> keepOwnerPubkeys)? onDmPushTicketSweep;

  /// Deletes profile visits and playback history for accounts outside the
  /// given pubkeys, returning the number of rows deleted. Switching accounts
  /// retains both. Set by the provider layer.
  Future<int> Function(Set<String> keepOwnerPubkeys)? onProfileVisitSweep;

  /// Owned people lists and deletion markers share an account lifetime.
  /// Hive may need to open first, so pass a fresh account reader.
  Future<int> Function(Set<String>? Function() readOwners)? onPeopleListsSweep;

  /// Deletes what is kept for accounts this device no longer knows: DM
  /// conversations, queued retractions, queued view events, received video
  /// DMs, DM push tickets, profile visits, playback history and owned people
  /// lists.
  ///
  /// A switch or sign-out keeps the departing account's rows for its return
  /// (#10276, #10290, #9772), but an account can later leave the
  /// known-accounts list without its own cleanup running: pruned as no longer
  /// restorable, or removed by a sign-out that failed part-way. Keeps the
  /// known accounts and the active one. Skipped when the list was never
  /// written or cannot be decoded, so an unreadable list never counts as "no
  /// accounts". Never throws.
  Future<void> sweepRowsOfUnknownAccounts() async {
    final keep = _ownersToKeep();
    if (keep == null) return;
    await _sweepUnknownDmPreferences(keep);
    await _sweepUnknownOwners(
      shareRecents?.sweepUnknown,
      keep,
      'share recents',
    );
    await _sweepUnknownOwners(onConversationSweep, keep, 'conversations');
    await _sweepUnknownOwners(onDirectMessageSweep, keep, 'kept DM rows');
    await _sweepUnknownOwners(onQueuedViewSweep, keep, 'queued view events');
    await _sweepUnknownOwners(onKeptDmVideoSweep, keep, 'kept video DMs');
    await _sweepUnknownOwners(onDmPushTicketSweep, keep, 'DM push tickets');
    await _sweepUnknownOwners(onProfileVisitSweep, keep, 'profile visits');
    await _sweepUnknownOwners(
      onPeopleListsSweep,
      _ownersToKeep,
      'owned people lists',
    );
  }

  Set<String>? _ownersToKeep() {
    try {
      final raw = _prefs.getString(kKnownAccountsKey);
      if (raw == null) return null;
      final active = _prefs.getString('current_user_pubkey_hex');
      return {
        if (raw.isNotEmpty)
          for (final entry in jsonDecode(raw) as List<dynamic>)
            KnownAccount.fromJson(entry as Map<String, dynamic>).pubkeyHex,
        if (active != null && active.isNotEmpty) active,
      };
    } on Object catch (e) {
      Log.warning(
        'Skipping the unknown-account sweep: known accounts unreadable: $e',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
      );
      return null;
    }
  }

  /// Removes ticket publication flags and moderation journals outside [keep].
  Future<void> _sweepUnknownDmPreferences(Set<String> keep) async {
    final known = {for (final pubkey in keep) pubkey.toLowerCase()};
    const prefixes = [
      NotificationPreferencesService.ticketsPublishedPrefix,
      ContentBlocklistRepository.moderationJournalPrefix,
    ];
    for (final key in _prefs.getKeys().toList()) {
      final prefix = prefixes.where(key.startsWith).firstOrNull;
      if (prefix == null) continue;
      if (known.contains(key.substring(prefix.length))) continue;
      try {
        await _prefs.remove(key);
      } on Object catch (e) {
        Log.warning(
          'Could not remove a DM preference of an unknown account: '
          '${e.runtimeType}',
          name: 'UserDataCleanupService',
          category: LogCategory.auth,
        );
      }
    }
  }

  Future<void> _sweepUnknownOwners<T>(
    Future<int> Function(T)? sweep,
    T keep,
    String rows,
  ) async {
    if (sweep == null) return;
    try {
      final deleted = await sweep(keep);
      if (deleted > 0) {
        Log.info(
          'Deleted $deleted $rows of accounts this device no longer knows',
          name: 'UserDataCleanupService',
          category: LogCategory.auth,
        );
      }
    } on Object catch (e, stackTrace) {
      Log.error(
        'Sweep of $rows failed: $e',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Optional callback invoked during session setup to claim legacy
  /// database rows (NULL ownerPubkey) for the current user.
  /// This prevents pre-multi-account rows from leaking across accounts.
  /// Set by the provider layer which has access to DAOs.
  Future<void> Function(String userPubkey)? onClaimLegacyRows;

  /// The set the withdrawn DM mute toggle stored (#7379).
  ///
  /// Nothing writes it any more, but installs that used the toggle still hold
  /// it, so account cleanup keeps clearing it rather than leaving one
  /// account's conversation ids for the next.
  static const String legacyMutedConversationsStorageKey =
      'muted_conversations';

  /// Keys that store user-specific data and should be cleared on identity change.
  /// Device/app settings like relay URLs, analytics preferences are NOT included.
  ///
  /// Entries reference the constant owned by the writing service wherever one
  /// exists, so renaming a key is a compile error here rather than a silent
  /// no-op. A copied literal cannot detect that its owner moved: the moderation
  /// pair below drifted exactly that way and stopped being cleared (#6985).
  static const List<String> userSpecificKeys = [
    CreationPromptStore.reminderKey,
    // List services
    CuratedListService.listsStorageKey,
    CuratedListService.defaultListDeletedStorageKey,
    CuratedListService.subscribedListsStorageKey,
    // Bookmark services
    BookmarksRepository.globalBookmarksStorageKey,
    BookmarksRepository.globalBookmarksRevisionStorageKey,
    BookmarksRepository.globalBookmarksVideoAddressesStorageKey,
    // Content history
    ContentReportingService.reportsStorageKey,
    ContentDeletionService.deletionsStorageKey,
    // Viewing history. The migration flag travels with the metrics it gates,
    // for the same reason the content-filter pair does.
    SeenVideosService.legacySeenVideosStorageKey,
    SeenVideosService.seenVideosMetricsStorageKey,
    SeenVideosService.seenVideosMigratedStorageKey,
    // Labeler subscriptions
    ModerationLabelService.subscribedLabelersStorageKey,
    ModerationLabelService.followingModerationEnabledStorageKey,
    // Content labels this account applies to its own uploads
    AccountLabelService.accountLabelStorageKey,
    LanguagePreferenceService.prefsKey,
    SubtitleLanguagePreferenceService.targetLanguageStorageKey,
    SubtitleLanguagePreferenceService.keepOriginalLanguagesStorageKey,
    AudioSharingPreferenceService.prefsKey,
    LocalePreferenceService.prefsKey,
    AppearanceRepository.preferenceKey,
    FeedAspectRatioPreferenceService.prefsKey,
    StatsVisibilityPreferences.showTotalLoopsKey,
    StatsVisibilityPreferences.showVideoLoopsKey,
    StatsVisibilityPreferences.showPublishedDateKey,
    // Per-category filter choices. The migration flag travels with the
    // preferences it guards: clearing one without the other leaves the next
    // account with an empty map instead of the defaults.
    LegacyContentFilterPreferences.storageKey,
    LegacyContentFilterPreferences.migrationStorageKey,
    LegacyContentFilterPreferences.adultPreferenceStorageKey,
    // Feed filters. showDivineHostedOnly defaults to ON, so inheriting a
    // relaxed value would leave the incoming account less protected than a
    // fresh one.
    DivineHostFilterService.showDivineHostedOnlyStorageKey,
    VideoProvenanceFilterService.showVerifiedOnlyStorageKey,
    // Direct messages
    legacyMutedConversationsStorageKey,
    // Sound library. SavedSoundsService is pubkey-scoped and swept
    // separately; this second store is not scoped and was missed.
    SoundLibraryService.customSoundsStorageKey,
    // Developer override of the Confirmation answer: it forces a result for
    // the signed-in account, so the next account must see its own real one.
    confirmationAccessOverrideKey,
    // TOS acceptance (user must re-accept on new account)
    ...TermsAcceptanceKeys.all,
  ];

  // Unbound account stores also project typed keys directly, including dynamic
  // trusted-labeler entries. Classify by key so malformed values are cleared too.
  static Set<String> _userSpecificKeysIn(SharedPreferences prefs) => {
    ...userSpecificKeys,
    ...prefs.getKeys().where(
      (key) => AccountPreferenceRegistry.accepts(key, null),
    ),
  };

  /// Checks for retained account preferences after live services have reset.
  ///
  /// Reloading the content filter recreates its completed-migration marker
  /// even when cleanup removed both preference payloads. That exact empty
  /// state is safe to settle; incomplete markers and retained settings are not.
  /// The marker remains account-scoped and cleanup removes it before reset.
  static bool hasRetainedUserSpecificDataAfterReset(SharedPreferences prefs) {
    return _userSpecificKeysIn(prefs).any((key) {
      if (!prefs.containsKey(key)) return false;
      return key != LegacyContentFilterPreferences.migrationStorageKey ||
          prefs.get(key) != true ||
          prefs.containsKey(LegacyContentFilterPreferences.storageKey) ||
          prefs.containsKey(
            LegacyContentFilterPreferences.adultPreferenceStorageKey,
          );
    });
  }

  /// Legacy owner-scoped preference keys that contain user data but may still
  /// need to survive a same-user non-destructive logout.
  static const List<String> ownerScopedLegacyKeys = ['vine_drafts'];

  static const String legacyDraftOwnerKey = 'vine_drafts_owner_pubkey_hex';

  /// Classified dynamic cache prefixes whose keys embed their account owner.
  ///
  /// The preference-key guard reads this list by name. Cleanup preserves these
  /// families during identity changes because their scope prevents cross-user
  /// leakage. Targeted destructive removal uses each owner's key helper.
  static const List<String> identityChangePrefixes = [
    AccountPreferenceStore.legacyImportStoragePrefix,
    ContentBlocklistRepository.moderationJournalPrefix,
    BadgeClaimantRules.storagePrefix,
    ClassicsWarmup.storagePrefix,
    CreationPromptStore.storagePrefix,
    ExploreTabPreference.storagePrefix,
    FindPeopleDismissalStore.storagePrefix,
    ForYouCreatorPreferences.storagePrefix,
    SeriesStartNudgeStore.storagePrefix,
    SharedPreferencesAnnouncementStore.storagePrefix,
    CreatorWeekRepository.milestonePrefix,
    FunnelcakeCreatorHighlightsRepository.presentationPrefix,
    FunnelcakeCreatorHighlightsRepository.invitePrefix,
    CuratedListRecoveryJournal.storagePrefix,
    CuratedListRecoveryStorage.quarantinePrefix,
    CuratedListRelayEvidence.storagePrefix,
    // Durable authorization tombstones survive same-pubkey account re-adds.
    CuratedListRecoveryStorage.generationPrefix,
    'following_list_', // follow cache per pubkey
    'following_prefetch_complete_', // successful auth prefetch per pubkey
    'relay_discovery_', // relay discovery cache per npub
    'curated_list_default_cleanup:', // unfinished default deletion per owner
  ];

  /// Checks if user-specific data should be cleared for the given pubkey.
  ///
  /// Returns true if:
  /// - A required cleanup attempt has not finished, including after a restart
  /// - A different user was previously logged in (pubkey mismatch)
  /// - No pubkey stored but user-specific data exists (orphaned data)
  ///
  /// Returns false if:
  /// - Same user is logging in (pubkey matches)
  /// - Fresh install with no existing data
  bool shouldClearDataForUser(String currentPubkeyHex) {
    // Required cleanup remains mandatory even if the last attempt removed
    // every orphaned preference, or the same owner tries signing in again.
    if (_prefs.containsKey(PendingAccountCleanup.storageKey)) return true;
    final storedPubkey = _prefs.getString('current_user_pubkey_hex');

    // If same user, no cleanup needed
    if (storedPubkey == currentPubkeyHex) {
      return false;
    }

    // If different user was stored, cleanup needed
    if (storedPubkey != null && storedPubkey != currentPubkeyHex) {
      return true;
    }

    // No stored pubkey - check if orphaned user data exists. Owner-scoped
    // legacy data may belong to the same account after Remove from Device; keep
    // it only when the preserved owner marker matches the logging-in pubkey.
    for (final key in _userSpecificKeysIn(_prefs)) {
      if (_prefs.containsKey(key)) {
        return true;
      }
    }
    for (final key in ownerScopedLegacyKeys) {
      if (!_prefs.containsKey(key)) continue;
      if (key == 'vine_drafts' &&
          _prefs.getString(legacyDraftOwnerKey) == currentPubkeyHex) {
        continue;
      }
      return true;
    }

    // Fresh install, no cleanup needed
    return false;
  }

  /// Marks preserved legacy owner-scoped data as belonging to [userPubkey].
  ///
  /// Remove-from-device clears the current-session pubkey while intentionally
  /// preserving local drafts. This marker lets the next same-user login migrate
  /// those drafts without treating them as foreign orphaned data.
  Future<void> markOwnerScopedLegacyDataForUser(String userPubkey) async {
    if (_prefs.containsKey('vine_drafts')) {
      await _prefs.setString(legacyDraftOwnerKey, userPubkey);
    }
  }

  /// Deletes only data whose ownership can be attributed to [userPubkey].
  ///
  /// [preserveActiveSession] is false when no other account session needs
  /// device-wide state preserved.
  ///
  /// Throws [StateError] when a preference cannot be removed, and
  /// [ShareRecentsStorageException] when the account's share recents cannot,
  /// and propagates database cleanup failures so callers can retry the
  /// incomplete deletion.
  /// Unattributable retained recovery bytes keep deletion incomplete.
  Future<int> deleteAccountData(
    String userPubkey, {
    required String userNpub,
    required bool preserveActiveSession,
  }) {
    Future<int> clear() => _deleteAccountData(
      userPubkey,
      userNpub: userNpub,
      preserveActiveSession: preserveActiveSession,
    );
    // Removing an inactive account must not retire the active account's lease.
    return preserveActiveSession
        ? _listSessions.writes.runExclusive(clear)
        : _listSessions.clearCaches(clear);
  }

  Future<int> _deleteAccountData(
    String userPubkey, {
    required String userNpub,
    required bool preserveActiveSession,
  }) async {
    final pending = PendingAccountCleanup.read(_prefs);
    if (pending != null &&
        !pending.covers(
          userPubkey: userPubkey,
          isIdentityChange: false,
          deleteUserData: true,
          preserveActiveSession: preserveActiveSession,
        )) {
      throw const CuratedListRecoveryException();
    }
    final requiredCleanup =
        pending ??
        PendingAccountCleanup(
          userPubkey: userPubkey,
          isIdentityChange: false,
          deleteUserData: true,
          preserveActiveSession: preserveActiveSession,
        );
    try {
      await requiredCleanup.record(_prefs);
    } on Object {
      if (PendingAccountCleanup.readbackUnknown(_prefs)) {
        _listSessions.markRecoveryReadbackUnknown();
      }
      rethrow;
    }
    if (!await CuratedListRecoveryStorage.verifyValue(
      _prefs,
      PendingAccountCleanup.storageKey,
      _prefs.getString(PendingAccountCleanup.storageKey),
    )) {
      throw const CuratedListRecoveryException();
    }
    await onAccountStateWritesStop?.call(userPubkey);
    await shareRecents?.clearFor(userPubkey);
    // Intent readback can discard optimistic values from native writes that
    // were still pending. Inspect committed owner data only after their drain.
    await _prefs.reload();
    await CuratedListRecoveryJournal.invalidateOwner(_prefs, userPubkey);
    var clearedCount = 0;

    Future<void> remove(String key) async {
      if (!_prefs.containsKey(key)) return;
      if (!await _prefs.remove(key)) {
        throw StateError('Could not remove account data');
      }
      clearedCount++;
    }

    await _listDraftArchive?.removeOwner(userPubkey);
    if (!preserveActiveSession) {
      await CuratedListRecoveryJournal.migrateEmbeddedRecords(
        _prefs,
        legacyOwner: _prefs.getString('current_user_pubkey_hex'),
        deletingOwner: userPubkey,
      );
      for (final key in _userSpecificKeysIn(_prefs)) {
        await remove(key);
      }
      final draftOwner = _prefs.getString(legacyDraftOwnerKey);
      if (draftOwner == null || draftOwner == userPubkey) {
        for (final key in ownerScopedLegacyKeys) {
          await remove(key);
        }
        await remove(legacyDraftOwnerKey);
      }
    }

    if (_prefs.getString(legacyDraftOwnerKey) == userPubkey) {
      for (final key in ownerScopedLegacyKeys) {
        await remove(key);
      }
      await remove(legacyDraftOwnerKey);
    }

    await remove(PrefsCuratedListStore.pendingDefaultDeletionKey(userPubkey));
    clearedCount += (await CuratedListRecoveryJournal.removeOwnerEvidence(
      _prefs,
      userPubkey,
    )).length;
    if (!await CuratedListRelayEvidence.removeOwner(_prefs, userPubkey)) {
      throw const CuratedListRecoveryException();
    }
    for (final key in ContentBlocklistRepository.localAccountKeys(userPubkey)) {
      await remove(key);
    }
    await remove(ClassicsWarmup.storageKey(userPubkey));
    await remove(CreationPromptStore.storageKey(userPubkey));
    await remove(ExploreTabPreference.storageKey(userPubkey));
    await remove(
      SharedPreferencesHashtagSubscriptionStore.storageKey(userPubkey),
    );
    for (final kind in SyncItemKind.values) {
      await remove(PrefsSyncStateStore.appliedStorageKey(kind, userPubkey));
    }
    for (final key in AgeVerificationService.accountKeys(userPubkey)) {
      await remove(key);
    }
    await remove(FindPeopleDismissalStore.storageKey(userPubkey));
    await remove(ForYouCreatorPreferences.storageKey(userPubkey));
    await remove(SeriesStartNudgeStore.storageKey(userPubkey));
    await remove(FollowingCacheRecord.storageKey(userPubkey));
    await remove(FollowingVisits.key(userPubkey));
    await remove(BadgeClaimantRules.storageKey(userPubkey));
    await remove(followingPrefetchMarkerKey(userPubkey));
    await remove(MinorAccountReviewStatusStore.storageKey(userPubkey));
    await remove(MessagesPreferenceService.storageKey(userPubkey));
    await remove(DmVideoBlurPreferenceService.storageKey(userPubkey));
    await remove(DmTypingPreferenceService.storageKey(userPubkey));
    await remove(EmailConfirmationRepository.storageKey(userPubkey));
    for (final key in AccountStateRepository.localAccountKeys(
      _prefs,
      userPubkey,
    )) {
      await remove(key);
    }
    await remove(
      FunnelcakeCreatorHighlightsRepository.presentationKey(userPubkey),
    );
    await remove(FunnelcakeCreatorHighlightsRepository.inviteKey(userPubkey));
    await remove(CreatorWeekRepository.milestoneKey(userPubkey));
    for (final key in BadgeRepository.localAccountKeys(userPubkey)) {
      await remove(key);
    }
    for (final key in DmSyncState.readStateStorageKeys(userPubkey)) {
      await remove(key);
    }
    await remove(NotificationRepository.readStateStorageKey(userPubkey));
    await remove(
      NotificationPreferencesService.ticketsPublishedStorageKey(userPubkey),
    );
    await remove(ContentBlocklistRepository.moderationJournalKey(userPubkey));
    await remove(AccountPreferenceStore.migrationStorageKey(userPubkey));
    await remove(AccountPreferenceStore.legacyImportStorageKey(userPubkey));
    await remove(
      AccountPreferenceStore.notificationMigrationStorageKey(userPubkey),
    );
    if (_prefs.getString(AccountPreferenceStore.projectionOwnerStorageKey) ==
        userPubkey) {
      await remove(AccountPreferenceStore.projectionOwnerStorageKey);
    }
    await remove(RelayDiscoveryService.cacheStorageKey(userNpub));

    await onDatabaseCleanup?.call(
      userPubkey: userPubkey,
      deleteUserData: true,
      preserveActiveSession: preserveActiveSession,
    );
    // The database cleanup reads it to find the sound files to delete.
    await remove(SavedSoundsService.accountStorageKey(userPubkey));
    await sweepRowsOfUnknownAccounts();
    try {
      await requiredCleanup.complete(_prefs);
    } on Object {
      if (PendingAccountCleanup.readbackUnknown(_prefs)) {
        _listSessions.markRecoveryReadbackUnknown();
      }
      rethrow;
    }
    if (!await CuratedListRecoveryStorage.verifyValue(
      _prefs,
      PendingAccountCleanup.storageKey,
      null,
    )) {
      throw const CuratedListRecoveryException();
    }
    return clearedCount;
  }

  /// Clears all user-specific data from SharedPreferences.
  ///
  /// This removes cached lists, bookmarks, mutes, viewing history,
  /// and other user-specific data while preserving device/app settings
  /// like analytics preferences. The saved relays go only when the account
  /// changes; sign-out removes them itself.
  ///
  /// Returns the number of keys that were cleared for tracking purposes.
  /// Clears user-specific data from SharedPreferences.
  ///
  /// Account-scoped caches are preserved across identity changes. Destructive
  /// cleanup removes only the known account's pubkey-scoped entries.
  /// Required cleanup failures use one payload-free type for every auth caller.
  Future<int> clearUserSpecificData({
    String? reason,
    bool isIdentityChange = false,
    String? userPubkey,
    bool deleteUserData = false,
    bool forgetAccount = false,
  }) async {
    try {
      final expectedPending = _prefs.get(PendingAccountCleanup.storageKey);
      PendingAccountCleanup? pendingAtEntry;
      try {
        pendingAtEntry = PendingAccountCleanup.read(_prefs);
      } on Object catch (error, stackTrace) {
        // Malformed intent still retires every old list writer before failing.
        return await _listSessions.clearCaches<int>(
          () => Future<int>.error(error, stackTrace),
        );
      }
      Future<int> runCleanup() async {
        if (_prefs.get(PendingAccountCleanup.storageKey) != expectedPending) {
          throw const UserDataCleanupException(
            'Required account cleanup scope changed',
          );
        }
        final pending = PendingAccountCleanup.read(_prefs);
        var resumedCount = 0;
        if (pending != null) {
          final activeOwner = _prefs.get('current_user_pubkey_hex');
          if (pending.deleteUserData &&
              !pending.preserveActiveSession &&
              activeOwner != null &&
              activeOwner != pending.userPubkey) {
            // Legacy destructive intent does not prove it may wipe this account.
            throw const UserDataCleanupException(
              'Required cleanup needs owner verification',
            );
          }
          // Resume the original scope first. A later identity change must not
          // silently downgrade a failed destructive sweep to another owner.
          resumedCount = pending.preserveActiveSession
              ? await _deleteAccountData(
                  pending.userPubkey!,
                  userNpub: NostrKeyUtils.encodePubKey(pending.userPubkey!),
                  preserveActiveSession: true,
                )
              : await _clearUserSpecificData(
                  reason: 'resume_required_cleanup',
                  isIdentityChange: pending.isIdentityChange,
                  userPubkey: pending.userPubkey,
                  deleteUserData: pending.deleteUserData,
                  forgetAccount: pending.forgetAccount,
                );
          // Replaying identity cleanup cannot consume a new forget request.
          if (pending.covers(
            userPubkey: userPubkey,
            isIdentityChange: isIdentityChange,
            deleteUserData: deleteUserData,
            preserveActiveSession: pending.preserveActiveSession,
            forgetAccount: forgetAccount,
          )) {
            return resumedCount;
          }
        }
        return resumedCount +
            await _clearUserSpecificData(
              reason: reason,
              isIdentityChange: isIdentityChange,
              userPubkey: userPubkey,
              deleteUserData: deleteUserData,
              forgetAccount: forgetAccount,
            );
      }

      // Replaying an inactive removal retains the active account's write lease.
      final preservesScope =
          pendingAtEntry?.preserveActiveSession == true &&
          pendingAtEntry!.covers(
            userPubkey: userPubkey,
            isIdentityChange: isIdentityChange,
            deleteUserData: deleteUserData,
            preserveActiveSession: true,
            forgetAccount: forgetAccount,
          );
      return preservesScope
          ? await _listSessions.writes.runExclusive(runCleanup)
          : await _listSessions.clearCaches(runCleanup);
    } on UserDataCleanupException {
      rethrow;
    } on Object catch (e, stackTrace) {
      // A cleanup failure must never become a partly established account.
      // Its cause may contain unreadable private cache or database payloads,
      // so only its type is logged.
      Log.error(
        'Account data cleanup failed (${e.runtimeType})',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
        stackTrace: stackTrace,
      );
      throw const UserDataCleanupException(
        'Could not clear account data safely',
      );
    }
  }

  Future<void> _archivePendingCuratedLists({String? deletingOwner}) async {
    final archive = _listDraftArchive;
    final owner = _prefs.getString('current_user_pubkey_hex');
    final raw = _prefs.getString(CuratedListService.listsStorageKey);
    if (archive == null ||
        owner == null ||
        owner == deletingOwner ||
        raw == null) {
      return;
    }
    if (!NostrHexUtils.isValidPubkey(owner)) {
      throw const CuratedListDraftArchiveException();
    }
    final values = jsonDecode(raw) as List;
    final pending = <CuratedList>[];
    for (final value in values) {
      if (value is! Map<String, dynamic> || value['pubkey'] != owner) continue;
      for (final label in ['ownerPubkey', 'authorPubkey']) {
        if (value.containsKey(label) && value[label] != owner) {
          throw const CuratedListDraftArchiveException();
        }
      }
      final row = CuratedList.fromJson(value);
      if (row.needsSync || row.nostrEventId == null) pending.add(row);
    }
    // An empty or partial live cache cannot cancel an unconsumed archive:
    // restoration may have been retired before its verified projection.
    if (pending.isEmpty) return;
    final previous = await archive.readOwner(owner);
    final retained = {
      for (final list in previous?.lists ?? <CuratedList>[])
        list.authorScopedId: list,
      for (final list in pending) list.authorScopedId: list,
    };
    await archive.replaceOwner(owner, retained.values.toList());
  }

  Future<int> _clearUserSpecificData({
    String? reason,
    bool isIdentityChange = false,
    String? userPubkey,
    bool deleteUserData = false,
    bool forgetAccount = false,
  }) async {
    final cleanupReason = reason ?? 'unspecified';
    Log.info(
      'Starting user data cleanup (reason: $cleanupReason, '
      'identityChange: $isIdentityChange, '
      'deleteUserData: $deleteUserData, '
      'forgetAccount: $forgetAccount, '
      'userPubkey: ${pubkeyForLogs(userPubkey, whenNull: "null")}, '
      'checking ${userSpecificKeys.length} keys)',
      name: 'UserDataCleanupService',
      category: LogCategory.auth,
    );

    final requiredCleanup = deleteUserData || isIdentityChange || forgetAccount
        ? PendingAccountCleanup(
            userPubkey: userPubkey,
            isIdentityChange: isIdentityChange,
            deleteUserData: deleteUserData,
            forgetAccount: forgetAccount,
          )
        : null;
    // A refusal must stop before the first cache removal; otherwise a restart
    // would lose the only evidence that database cleanup is still required.
    await requiredCleanup?.record(_prefs);
    // A plain sign-out records no blocking to-do, so its owner is remembered
    // until its rows are cleared and the next sign-in retries them (#8587).
    final unfinishedOwner = requiredCleanup == null ? userPubkey : null;
    if (unfinishedOwner != null) {
      await _rememberUnfinishedSignOut(unfinishedOwner);
    }
    var databaseCleanupFailed = false;
    if ((deleteUserData || forgetAccount) && userPubkey != null) {
      await onAccountStateWritesStop?.call(userPubkey);
      await shareRecents?.clearFor(userPubkey);
      // The intent's readback may have preceded a held native projection.
      // Refresh after it settles before enumerating keys or checking ownership.
      await _prefs.reload();
    }

    int clearedCount = 0;
    final clearedKeys = <String>[];

    Future<void> remove(String key, {String? diagnosticKey}) async {
      if (!_prefs.containsKey(key)) return;
      if (!await _prefs.remove(key)) {
        throw const UserDataCleanupException('Could not clear account cache');
      }
      clearedCount++;
      clearedKeys.add(diagnosticKey ?? key);
    }

    if (deleteUserData && userPubkey != null) {
      await CuratedListRecoveryJournal.invalidateOwner(_prefs, userPubkey);
    }
    // The stored marker describes the departing account. Identity-change
    // callers may pass the incoming account, so it cannot scope legacy rows.
    await CuratedListRecoveryJournal.migrateEmbeddedRecords(
      _prefs,
      legacyOwner: _prefs.getString('current_user_pubkey_hex'),
      deletingOwner: deleteUserData ? userPubkey : null,
    );
    if (deleteUserData && userPubkey != null) {
      final removed = await CuratedListRecoveryJournal.removeOwnerEvidence(
        _prefs,
        userPubkey,
      );
      clearedCount += removed.length;
      clearedKeys.addAll(removed);
      if (!await CuratedListRelayEvidence.removeOwner(_prefs, userPubkey)) {
        throw const CuratedListRecoveryException();
      }
    } else if (deleteUserData &&
        _prefs.getKeys().any(
          (key) => key.startsWith(CuratedListRelayEvidence.storagePrefix),
        )) {
      throw const CuratedListRecoveryException();
    }

    // The outgoing marker, not an identity-change caller's incoming pubkey,
    // owns these bytes. Archive before the first removal; failure keeps cache.
    await _archivePendingCuratedLists(
      deletingOwner: deleteUserData || forgetAccount ? userPubkey : null,
    );
    if ((deleteUserData || forgetAccount) && userPubkey != null) {
      await _listDraftArchive?.removeOwner(userPubkey);
    }

    // Clear unscoped account keys, including typed account projections.
    for (final key in _userSpecificKeysIn(_prefs)) {
      await remove(key);
    }

    if (isIdentityChange) {
      // The next account must not use, or publish, this account's relays. Not
      // in [userSpecificKeys]: any key there also marks data as left behind.
      await remove(SharedPreferencesRelayStorage.defaultKey);
      await remove(SharedPreferencesRelayStorage.defaultRemovedRelaysKey);
    }

    if (deleteUserData || isIdentityChange) {
      for (final key in ownerScopedLegacyKeys) {
        await remove(key);
      }
      await remove(legacyDraftOwnerKey);
    }

    // Preserve owner-scoped libraries on an ordinary identity switch. Their
    // sync cursors must be removed with their data on a destructive deletion,
    // so a refused removal cannot later publish false remote tombstones.
    if ((deleteUserData || forgetAccount) && userPubkey != null) {
      await remove(ClassicsWarmup.storageKey(userPubkey));
      await remove(CreationPromptStore.storageKey(userPubkey));
      await remove(ExploreTabPreference.storageKey(userPubkey));
    }
    if (deleteUserData && userPubkey != null && userPubkey.isNotEmpty) {
      for (final key in ContentBlocklistRepository.localAccountKeys(
        userPubkey,
      )) {
        await remove(key);
      }
      await remove(PrefsCuratedListStore.pendingDefaultDeletionKey(userPubkey));
      for (final kind in SyncItemKind.values) {
        await remove(PrefsSyncStateStore.appliedStorageKey(kind, userPubkey));
      }
      for (final key in AgeVerificationService.accountKeys(userPubkey)) {
        await remove(key);
      }
      for (final key in [
        SharedPreferencesHashtagSubscriptionStore.storageKey(userPubkey),
        FindPeopleDismissalStore.storageKey(userPubkey),
        ForYouCreatorPreferences.storageKey(userPubkey),
        SeriesStartNudgeStore.storageKey(userPubkey),
        FollowingCacheRecord.storageKey(userPubkey),
        BadgeClaimantRules.storageKey(userPubkey),
        followingPrefetchMarkerKey(userPubkey),
        MinorAccountReviewStatusStore.storageKey(userPubkey),
      ]) {
        await remove(key);
      }
    }

    // Forgetting an account removes its sync journals without deleting its
    // retained libraries. An ordinary switch preserves every owner's journal.
    if ((deleteUserData || forgetAccount) &&
        userPubkey != null &&
        userPubkey.isNotEmpty) {
      for (final key in AccountStateRepository.localAccountKeys(
        _prefs,
        userPubkey,
      )) {
        await remove(key);
      }
      await remove(
        FunnelcakeCreatorHighlightsRepository.presentationKey(userPubkey),
      );
      await remove(
        FunnelcakeCreatorHighlightsRepository.inviteKey(userPubkey),
        diagnosticKey: FunnelcakeCreatorHighlightsRepository.invitePrefix,
      );
      await remove(
        CreatorWeekRepository.milestoneKey(userPubkey),
        diagnosticKey: CreatorWeekRepository.milestonePrefix,
      );
      // The cache holds the account's email address. A plain switch keeps
      // it so a returning account stays locked until Keycast answers.
      await remove(
        EmailConfirmationRepository.storageKey(userPubkey),
        diagnosticKey: EmailConfirmationRepository.storagePrefix,
      );
      for (final key in BadgeRepository.localAccountKeys(userPubkey)) {
        await remove(key);
      }
      for (final key in DmSyncState.readStateStorageKeys(userPubkey)) {
        await remove(key);
      }
      await remove(NotificationRepository.readStateStorageKey(userPubkey));
      await remove(
        NotificationPreferencesService.ticketsPublishedStorageKey(userPubkey),
      );
      await remove(ContentBlocklistRepository.moderationJournalKey(userPubkey));
      await remove(AccountPreferenceStore.migrationStorageKey(userPubkey));
      await remove(
        AccountPreferenceStore.legacyImportStorageKey(userPubkey),
        diagnosticKey: AccountPreferenceStore.legacyImportStoragePrefix,
      );
      await remove(
        AccountPreferenceStore.notificationMigrationStorageKey(userPubkey),
      );
      if (_prefs.getString(AccountPreferenceStore.projectionOwnerStorageKey) ==
          userPubkey) {
        await remove(AccountPreferenceStore.projectionOwnerStorageKey);
      }
    }

    // Clear user-specific database tables (DMs, conversations, notifications,
    // and optionally per-user DAO rows when deleteUserData is true)
    if (onDatabaseCleanup != null) {
      try {
        await onDatabaseCleanup!(
          userPubkey: userPubkey,
          deleteUserData: deleteUserData,
          preserveActiveSession: false,
          forgetAccount: forgetAccount,
        );
        Log.info(
          'Database cleanup complete',
          name: 'UserDataCleanupService',
          category: LogCategory.auth,
        );
      } catch (e, stackTrace) {
        Log.error(
          'Database cleanup failed (${e.runtimeType})',
          name: 'UserDataCleanupService',
          category: LogCategory.auth,
          stackTrace: stackTrace,
        );
        // An account switch must fail closed: proceeding after its shared
        // database cleanup fails can expose the departing account's local DM
        // state to the incoming session. A plain sign-out does not block on
        // it: its owner stays remembered and the next sign-in retries.
        if (deleteUserData || forgetAccount || isIdentityChange) {
          rethrow;
        }
        databaseCleanupFailed = true;
        await _clearSharedStoresAfterFailedSignOut();
      }
    }

    if (deleteUserData && userPubkey != null && userPubkey.isNotEmpty) {
      // The database cleanup reads it to find the sound files to delete.
      await remove(SavedSoundsService.accountStorageKey(userPubkey));
    }

    await sweepRowsOfUnknownAccounts();
    // Only acknowledged preference removals and completed required database
    // cleanup may release the durable account boundary.
    await requiredCleanup?.complete(_prefs);
    if (unfinishedOwner != null &&
        !databaseCleanupFailed &&
        !await _forgetUnfinishedSignOut(unfinishedOwner)) {
      Log.warning(
        'Could not drop the finished sign-out cleanup of '
        '${pubkeyForLogs(unfinishedOwner)}; a later sign-in repeats it',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
      );
    }

    // Log detailed cleanup results for observability
    if (clearedCount > 0) {
      Log.info(
        'User data cleanup complete: cleared $clearedCount entries',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
      );
      Log.debug(
        'Cleared keys: ${clearedKeys.join(", ")}',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
      );
    } else {
      Log.debug(
        'User data cleanup: no data to clear',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
      );
    }

    return clearedCount;
  }

  /// Accounts whose plain sign-out has not finished clearing their database
  /// rows. Without it nothing retried them once the marker was gone (#8587).
  static const String unfinishedSignOutCleanupKey =
      'unfinished_sign_out_cleanup_owners';

  /// Device bookkeeping that names accounts so their cleanup can finish under
  /// whichever account signs in next; the identity sweep must keep it.
  static const List<String> deviceScopedPrefsKeys = [
    unfinishedSignOutCleanupKey,
  ];

  Future<void> _rememberUnfinishedSignOut(String owner) async {
    List<String> owners;
    try {
      owners = _prefs.getStringList(unfinishedSignOutCleanupKey) ?? [];
    } on Object {
      // An unreadable record is replaced, or every sign-out would fail here.
      owners = [];
    }
    if (owners.contains(owner)) return;
    final stored = await _prefs.setStringList(unfinishedSignOutCleanupKey, [
      ...owners,
      owner,
    ]);
    if (!stored) {
      throw const UserDataCleanupException(
        'Could not record the sign-out cleanup',
      );
    }
  }

  /// Returns false when the record could not be updated.
  Future<bool> _forgetUnfinishedSignOut(String owner) async {
    final owners = _prefs.getStringList(unfinishedSignOutCleanupKey);
    if (owners == null || !owners.contains(owner)) return true;
    final remaining = [...owners]..remove(owner);
    return remaining.isEmpty
        ? _prefs.remove(unfinishedSignOutCleanupKey)
        : _prefs.setStringList(unfinishedSignOutCleanupKey, remaining);
  }

  Future<void> _clearSharedStoresAfterFailedSignOut() async {
    try {
      await onSharedStoresCleanup?.call();
    } on Object catch (e, stackTrace) {
      Log.error(
        'Shared store cleanup after a failed sign-out failed '
        '(${e.runtimeType})',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
        stackTrace: stackTrace,
      );
    }
  }

  /// Deletes the DM rows a plain sign-out left behind, for every account
  /// other than [incomingPubkey], whose own rows are left alone.
  ///
  /// Only owner-scoped rows are touched, so this is safe on every sign-in,
  /// restore and refresh. Never throws: an entry whose cleanup fails again,
  /// and the incoming account's own entry, stay for a later sign-in.
  Future<void> retryUnfinishedSignOutCleanup({
    required String incomingPubkey,
  }) async {
    final List<String> owners;
    try {
      owners = _prefs.getStringList(unfinishedSignOutCleanupKey) ?? const [];
    } on Object catch (e, stackTrace) {
      Log.warning(
        'Unfinished sign-out cleanups unreadable (${e.runtimeType})',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
        stackTrace: stackTrace,
      );
      return;
    }
    final cleanup = onDepartedAccountDmCleanup;
    if (cleanup == null) return;
    for (final owner in owners) {
      if (owner == incomingPubkey) continue;
      try {
        await cleanup(owner);
        if (!await _forgetUnfinishedSignOut(owner)) {
          throw const UserDataCleanupException(
            'Could not drop a finished sign-out cleanup',
          );
        }
      } on Object catch (e, stackTrace) {
        Log.warning(
          'Retried sign-out cleanup for ${pubkeyForLogs(owner)} failed '
          '(${e.runtimeType}); kept for a later sign-in',
          name: 'UserDataCleanupService',
          category: LogCategory.auth,
          stackTrace: stackTrace,
        );
      }
    }
  }

  /// Claims legacy database rows (NULL ownerPubkey) for [userPubkey].
  ///
  /// Should be called during session setup so pre-multi-account data is
  /// attributed to the current user and no longer visible to other accounts.
  Future<void> claimLegacyRows(String userPubkey) async {
    if (onClaimLegacyRows == null) return;
    try {
      await onClaimLegacyRows!(userPubkey);
      Log.info(
        'Legacy row claim complete for ${pubkeyForLogs(userPubkey)}',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
      );
    } catch (e) {
      Log.error(
        'Legacy row claim failed: $e',
        name: 'UserDataCleanupService',
        category: LogCategory.auth,
      );
    }
  }
}

class UserDataCleanupException implements Exception {
  const UserDataCleanupException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  /// [message] plus which check refused, safe to log.
  ///
  /// [toString] leaves [cause] out because a cause can carry private row
  /// contents. An [AccountStorageException] names only a fixed check, so its
  /// text is kept; any other cause contributes its type alone.
  String get diagnostic => switch (cause) {
    null => message,
    final AccountStorageException storage => '$message (${storage.message})',
    final other => '$message (${other.runtimeType})',
  };

  @override
  String toString() => message;
}
