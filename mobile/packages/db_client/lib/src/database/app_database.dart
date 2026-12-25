// ABOUTME: Main Drift database for OpenVine's shared Nostr database.
// ABOUTME: Provides reactive queries for events, profiles, metrics,
// ABOUTME: and uploads.

import 'package:db_client/db_client.dart';
import 'package:db_client/src/database/draft_library_index.dart';
import 'package:drift/drift.dart';
import 'package:meta/meta.dart';

part 'app_database.g.dart';

/// Default retention period for notifications (7 days)
const _notificationRetentionDays = 7;

/// The DM gift-wrap dedup index, unique per account rather than per device.
///
/// An outgoing row stores the recipient's wrap id and a kind-4 id is shared by
/// both ends, so with both accounts on one device the id sits on two accounts'
/// rows (#6645). Every place that creates the index uses this one definition.
const _dmGiftWrapIndexSql =
    'CREATE UNIQUE INDEX IF NOT EXISTS idx_dm_gift_wrap_id '
    'ON direct_messages (gift_wrap_id, owner_pubkey)';

/// Tables that legacy-v1 normalization creates and the v2 recovery probe
/// checks.
@visibleForTesting
const legacyV1NormalizationRepairTables = <String>[
  'personal_reposts',
  'nip05_verifications',
  'pending_actions',
  'drafts',
  'clips',
  'clip_categories',
  'direct_messages',
  'conversations',
  'outgoing_dms',
  'pending_profile_saves',
  'dm_message_reactions',
  'pending_view_events',
  'pending_reports',
  'pending_product_events',
  'pending_gift_wraps',
  'processed_gift_wraps',
  'identity_events',
  'identity_verifications',
  'vanished_profiles',
  'seen_videos',
  'conversation_dismissals',
];

/// Indexes created by legacy-v1 normalization that the v2 recovery probe
/// checks.
@visibleForTesting
const legacyV1NormalizationRepairIndexes = <String>[
  'idx_event_kind_created_at_v36',
  'idx_event_pubkey_created_at_v36',
  'idx_event_pubkey_kind_d_tag_created_at_v36',
  'idx_event_created_at_v36',
  'idx_event_expire_at_v36',
  'idx_dm_reactions_unique_live',
  'idx_pending_product_events_owner',
  'idx_personal_reactions_addressable_id',
  'idx_notification_owner_timestamp',
  'idx_seen_videos_last_seen_at',
  'idx_clip_category_id',
  'idx_clip_category_owner_pubkey',
];

/// The columns v31 adds (#10012): for a DM reaction, its removal, or a
/// delete-for-everyone, the members an attempt delivered it to and the wraps
/// a fallback-pool relay accepted while a member's inbox could not be read.
const _v31HeldWrapColumns = <(String, String)>[
  ('dm_message_reactions', 'held_reaction_wraps'),
  ('dm_message_reactions', 'held_removal_wraps'),
  ('direct_messages', 'held_deletion_wraps'),
];

/// Columns v34 added: the unconfirmed recipient wrap a queued DM re-sends
/// (#8441). Withheld from an earlier version for the same reason as
/// [_v31HeldWrapColumns].
const _v34Columns = <(String, String)>[
  ('outgoing_dms', 'unconfirmed_recipient_wrap_json'),
];

/// Main application database using Drift
///
/// This database uses SQLite (divine_db.db) to store all Nostr events,
/// user profiles, video metrics, and other app data.
@DriftDatabase(
  tables: [
    // TODO(any): investigate to possibly remove this table if not needed
    NostrEvents,
    UserProfiles,
    VideoMetrics,
    ProfileStats,
    Notifications,
    PendingUploads,
    PersonalReactions,
    PersonalReposts,
    PersonalEvents,
    PendingActions,
    Nip05Verifications,
    Drafts,
    Clips,
    ClipCategories,
    DirectMessages,
    DmMessageReactions,
    Conversations,
    ConversationDismissals,
    OutgoingDms,
    PendingViewEvents,
    PendingReports,
    PendingProductEvents,
    PendingGiftWraps,
    ProcessedGiftWraps,
    RemovedConversations,
    RemovedMessageIds,
    MyFollowers,
    PendingProfileSaves,
    IdentityEvents,
    IdentityVerifications,
    SeenVideos,
    VanishedProfiles,
    SavedCaptionStyles,
    SavedTitleStyles,
    SavedEffectStyles,
    ScheduledPosts,
    ConcordStoreEntries,
    SoundRequestStates,
    AccountSyncRecords,
    NotificationReads,
    NotificationReadMembers,
    ChallengeOwners,
    ChallengeRecords,
    DmPushTicketEntries,
    DmPushTicketRevocations,
    DmPushTicketHandoffs,
    DmNotifyRequests,
    ProfileVisits,
  ],
  daos: [
    UserProfilesDao,
    NostrEventsDao,
    VideoMetricsDao,
    ProfileStatsDao,
    NotificationsDao,
    PendingUploadsDao,
    PersonalEventsDao,
    PersonalReactionsDao,
    PersonalRepostsDao,
    PendingActionsDao,
    Nip05VerificationsDao,
    DraftsDao,
    ClipsDao,
    ClipCategoriesDao,
    DirectMessagesDao,
    DmReactionsDao,
    ConversationsDao,
    OutgoingDmsDao,
    PendingViewEventsDao,
    PendingReportsDao,
    PendingProductEventsDao,
    PendingGiftWrapsDao,
    ProcessedGiftWrapsDao,
    RemovedConversationsDao,
    RemovedMessageIdsDao,
    MyFollowersDao,
    PendingProfileSavesDao,
    IdentityEventsDao,
    IdentityVerificationsDao,
    SeenVideosDao,
    VanishedProfilesDao,
    SavedCaptionStylesDao,
    SavedTitleStylesDao,
    SavedEffectStylesDao,
    ScheduledPostsDao,
    ConcordStoreDao,
    SoundRequestStateDao,
    AccountSyncDao,
    ChallengeRecordsDao,
    DmPushTicketsDao,
    DmNotifyRequestsDao,
    ProfileVisitsDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Default constructor - uses platform-appropriate connection
  AppDatabase([QueryExecutor? e]) : super(e ?? openConnection());

  /// Constructor that accepts a custom QueryExecutor (for testing)
  AppDatabase.test(super.e);

  @override
  int get schemaVersion => 46;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _normalizeLegacyV1Schema();
      await _createClipCategoryIndexes();
      await customStatement(createDraftLibraryIndexSql);
    },
    onUpgrade: (m, from, to) async {
      if (from < 36 && to >= 36) {
        await _replaceEventCacheV36(m);
      }
      if (from < 2) {
        await _normalizeLegacyV1Schema(useV36CacheIndexes: to >= 36);
      }
      if (from < 3) {
        // Rebuilds the table from the current definition, so it lands on the
        // same shape whether normalization above created the legacy
        // three-column table or the current one.
        await m.alterTable(
          TableMigration(
            identityEvents,
            newColumns: [
              identityEvents.sourceCreatedAt,
              identityEvents.sourceEventId,
            ],
          ),
        );
        await _addColumnIfMissing(
          'profile_statistics',
          'follower_counts_updated_at',
          'INTEGER NULL',
        );
        await _backfillFollowerCountTimestamps();
      }
      if (from < 4) {
        await _migrateToV4ClipCategories(m);
      }
      if (from < 5) {
        // hadUpgrade suppresses the beforeOpen repair on this open, so every
        // earlier idempotent repair has to re-run here or a damaged pre-v5
        // database silently keeps its damage. from == 3 covers databases cut
        // at the original v3, before #6911 folded the follower columns into
        // it; from == 4 covers a clips table mutated out of shape.
        await _repairSchemaV3();
        await _migrateToV4ClipCategories(m);
        await _repairSchemaV5();
      }
      if (from < 6) {
        await _repairSchemaV6();
      }
      if (from < 7) {
        await _createConsolidatedIndexes(useV36CacheIndexes: to >= 36);
      }
      if (from < 8) {
        // hadUpgrade suppresses the beforeOpen repair on this open, so the
        // whole idempotent chain re-runs here for the same reason the
        // from < 5 block re-runs it: a damaged older database upgrading
        // straight to v8 would otherwise keep its damage until a later
        // launch that happens to perform no upgrade.
        await _repairSchemaV3();
        await _repairSchemaV5();
        await _repairSchemaV6();
        await _createConsolidatedIndexes(useV36CacheIndexes: to >= 36);
        await _repairSchemaV8();
      }
      if (from < 9) {
        await m.createTable(removedConversations);
      }
      if (from < 10) {
        await _repairSchemaV10();
      }
      if (from < 11) {
        await _repairSchemaV11();
      }
      if (from < 12) {
        await _migrateToV12OwnerScopedDmKeys(m);
      }
      if (from < 13) {
        await m.createTable(personalEvents);
        // `createTable` does not emit `@TableIndex.sql` indexes, so a fresh
        // install and an upgraded database would otherwise disagree on the
        // index set — the same divergence #7040 had to backfill at v7.
        await _createPersonalEventIndexes();
      }
      if (from < 14) {
        await _repairSchemaV14();
      }
      if (from < 15) {
        await m.createTable(pendingReports);
      }
      if (from < 16) {
        await m.createTable(savedCaptionStyles);
        // `createTable` does not emit `@TableIndex.sql` indexes; see the
        // `from < 13` step above.
        await _createSavedCaptionStyleIndexes();
      }
      if (from < 17) {
        await m.createTable(savedTitleStyles);
        // `createTable` does not emit `@TableIndex.sql` indexes; see the
        // `from < 13` step above.
        await _createSavedTitleStyleIndexes();
      }
      if (from < 18) {
        await m.createTable(scheduledPosts);
        // `createTable` does not emit `@TableIndex.sql` indexes; see the
        // `from < 13` step above.
        await _createScheduledPostIndexes();
      }
      // Migration tests validate an intermediate version by calling this with
      // `to` capped, against that version's schema. A table created by a
      // later step is invisible to that check; a dropped table or a column
      // added to an existing table is not, so those steps also check `to`.
      // No column step above is newer than v14, the oldest version
      // migration_test.dart validates.
      if (from < 19 && to >= 19) {
        await _dropHashtagStats(m);
      }
      if (from < 20 && to >= 20) {
        await _repairSchemaV20();
      }
      if (from < 21 && to >= 21) {
        // Composite primary key, no `@TableIndex.sql`, so `createTable` is
        // the whole job; see the `from < 13` step.
        await m.createTable(removedMessageIds);
      }
      if (from < 22 && to >= 22) {
        await _addColumnIfMissing('outgoing_dms', 'environment', 'TEXT NULL');
      }
      if (from < 23 && to >= 23) {
        // Earlier chat previews used v22 without the DM environment column.
        // Upgrades skip beforeOpen repair, so normalize both v22 shapes here.
        await _addColumnIfMissing('outgoing_dms', 'environment', 'TEXT NULL');
        await m.createTable(concordStoreEntries);
      }
      if (from < 24 && to >= 24) {
        await m.createTable(soundRequestStates);
      }
      if (from < 25 && to >= 25) {
        // Dismissal previews also reported v24 before main reserved it for
        // sound requests. Preserve their rows and add the missing audio store.
        if (!await _tableExists('sound_request_states')) {
          await m.createTable(soundRequestStates);
        }
        await _addColumnIfMissing(
          'conversations',
          'is_dismissed',
          'INTEGER NOT NULL DEFAULT 0 CHECK (is_dismissed IN (0, 1))',
        );
        await _repairConversationDismissals();
      }
      // Earlier table rebuilds use the current definition. Honor intermediate
      // targets by withholding a column that belongs to v25.
      if (to < 25 &&
          (await _columnNames('conversations')).contains('is_dismissed')) {
        await customStatement(
          'ALTER TABLE conversations DROP COLUMN is_dismissed',
        );
      }
      if (from < 26 && to >= 26) {
        // Upgrades skip beforeOpen recovery. Preserve v25's repair behavior
        // when its cached column or independent dismissal store was lost.
        await _addColumnIfMissing(
          'conversations',
          'is_dismissed',
          'INTEGER NOT NULL DEFAULT 0 CHECK (is_dismissed IN (0, 1))',
        );
        await _repairConversationDismissals();
        await _addColumnIfMissing(
          'conversations',
          'last_message_created_at',
          'INTEGER NULL',
        );
        await _addColumnIfMissing(
          'conversations',
          'retained_message_ids',
          'TEXT NULL',
        );
      }
      if (from < 27 && to >= 27) {
        // Ranking previews used v25/v26 before main reserved those versions.
        // They may lack dismissal and retained-conversation storage; preserve
        // existing follower rows while completing the canonical schema.
        await _addColumnIfMissing(
          'conversations',
          'is_dismissed',
          'INTEGER NOT NULL DEFAULT 0 CHECK (is_dismissed IN (0, 1))',
        );
        await _repairConversationDismissals();
        await _addColumnIfMissing(
          'conversations',
          'last_message_created_at',
          'INTEGER NULL',
        );
        await _addColumnIfMissing(
          'conversations',
          'retained_message_ids',
          'TEXT NULL',
        );
        if (!await _tableExists('my_followers')) {
          await m.createTable(myFollowers);
        }
      }
      // The same holds for the v26 column.
      if (to < 26 &&
          (await _columnNames(
            'conversations',
          )).contains('last_message_created_at')) {
        await customStatement(
          'ALTER TABLE conversations DROP COLUMN last_message_created_at',
        );
      }
      if (to < 26 &&
          (await _columnNames('conversations')).contains(
            'retained_message_ids',
          )) {
        await customStatement(
          'ALTER TABLE conversations DROP COLUMN retained_message_ids',
        );
      }
      if (from < 28 && to >= 28) {
        // The earlier group preview used v27 before the follower cache landed.
        if (!await _tableExists('my_followers')) {
          await m.createTable(myFollowers);
        }
        await _repairSchemaV28();
      }
      // The `from < 9` step creates removed_conversations from the current
      // definition, so a target below v28 drops the v28 column again.
      if (to < 28 &&
          (await _columnNames(
            'removed_conversations',
          )).contains('rejoined_at')) {
        await customStatement(
          'ALTER TABLE removed_conversations DROP COLUMN rejoined_at',
        );
      }
      if (from < 30 && to >= 30) {
        await m.createTable(challengeOwners);
        await m.createTable(challengeRecords);
      }
      if (from < 29 && to >= 29) {
        await m.createTable(accountSyncRecords);
        await m.createTable(notificationReads);
        await m.createTable(notificationReadMembers);
      }
      if (from < 31 && to >= 31) {
        await _repairSchemaV31();
      }
      if (from < 32 && to >= 32) {
        await _migrateToV32OwnerScopedDedup(m);
      }
      if (from < 33 && to >= 33) {
        await _repairSchemaV33(m);
      }
      if (from < 34 && to >= 34) {
        await _addColumnIfMissing(
          'outgoing_dms',
          'unconfirmed_recipient_wrap_json',
          'TEXT NULL',
        );
      }
      if (from < 35 && to == 35) {
        // Only historical v35 targets index the old cache. Upgrades to v36
        // have already replaced it and must never scan the retired payloads.
        await customStatement(
          'CREATE INDEX IF NOT EXISTS idx_event_verified_created_at '
          'ON event (created_at DESC) WHERE signature_verified = 1',
        );
      }
      if (from < 39 && to >= 39) {
        await _ensureProcessedGiftWraps(m);
      }
      if (from < 41 && to >= 41) {
        await _ensurePendingViewEvents(m);
      }
      if (from < 42 && to >= 42) {
        await _ensureDmPushTickets(m);
      }
      await _withholdV39Columns(to);
      await _withholdV31Columns(to);
      await _withholdV34Columns(to);
      await _migrateVersionedColumns(to);
      if (from < 42 && to >= 42) {
        // Probe only after every step above, so it finds damage rather than
        // tables and columns this upgrade has not added yet: the repair
        // rebuilds the DM tables and rewrites rows.
        if (await _needsSchemaRepair(
          expectedVersion: from,
          useV36CacheIndexes: to >= 36,
        )) {
          await _repairDamagedSchema(to);
        }
        await _backfillPushTicketsBestEffort();
      }
      if (from >= 42) {
        // A database from v42 on ran this recovery on every open, including
        // the development shapes of the push-ticket tables. Upgrades skip
        // beforeOpen, so every upgrade from v42 on runs it instead.
        if (await _needsSchemaRepair(
          expectedVersion: from,
          useV36CacheIndexes: true,
        )) {
          await _repairDamagedSchema(to);
        } else {
          await _ensureDmPushTickets(m);
        }
      }
      if (from < 43 && to >= 43) {
        await m.createTable(savedEffectStyles);
        // `createTable` does not emit `@TableIndex.sql` indexes; see the
        // `from < 13` step above.
        await _createSavedEffectStyleIndexes();
      }
      if (from < 45 && to >= 45) {
        // Composite primary key, no `@TableIndex.sql`, so `createTable` is
        // the whole job; see the `from < 13` step.
        await m.createTable(profileVisits);
      }
      if (from < 46 && to >= 46) {
        // Reads every draft once, which is what each opening of the drafts
        // list did before.
        await customStatement(createDraftLibraryIndexSql);
      }
    },
    beforeOpen: (details) async {
      // Salvage may preserve only one of these local-only tables. A missing
      // generation must never authorize rows whose revocation history was lost.
      if (schemaVersion >= 30) {
        if (!await _tableExists('challenge_owners')) {
          await createMigrator().createTable(challengeOwners);
        }
        if (!await _tableExists('challenge_records')) {
          await createMigrator().createTable(challengeRecords);
        }
        await customStatement(
          'DELETE FROM challenge_records WHERE NOT EXISTS '
          '(SELECT 1 FROM challenge_owners o WHERE o.owner_pubkey = '
          'challenge_records.owner_pubkey '
          'AND o.generation = challenge_records.generation)',
        );
      }
      // v1 databases are normalized by onUpgrade. This guarded path remains
      // only as recovery for damaged or manually-mutated databases.
      if (!details.wasCreated && !details.hadUpgrade) {
        if (await _needsSchemaRepair(
          expectedVersion: details.versionNow,
          useV36CacheIndexes: details.versionNow >= 36,
        )) {
          await _repairDamagedSchema(details.versionNow);
        } else if (details.versionNow >= 42) {
          await _ensureDmPushTickets(createMigrator());
        }
      }

      // Readers rely on expired rows being gone. The encrypted startup probe
      // also depends on the event delete to detect damaged pages. The two
      // cache size sweeps can wait for foreground idle.
      await runStartupCleanup(includeCacheMaintenance: false);
    },
  );

  /// The idempotent recovery for already-shipped schema damage. Upgrades
  /// must run it themselves because their beforeOpen skips this recovery.
  Future<void> _repairDamagedSchema(int version) async {
    await _normalizeLegacyV1Schema(
      useV36CacheIndexes: version >= 36,
    );
    await _repairSchemaV3();
    await _repairSchemaV5();
    await _repairSchemaV6();
    await _createConsolidatedIndexes(
      useV36CacheIndexes: version >= 36,
    );
    await _repairSchemaV8();
    await _repairSchemaV10();
    await _repairSchemaV11();
    await _migrateToV12OwnerScopedDmKeys();
    await _repairSchemaV14();
    await _repairSchemaV20();
    await _repairConversationDismissals();
    await _repairSchemaV28();
    if (version >= 33) {
      await _repairSchemaV33(createMigrator());
    }
    await _withholdV31Columns(version);
    await _withholdV34Columns(version);
    await _migrateVersionedColumns(version);
    await _withholdV39Columns(version);
    if (version >= 42) {
      await _ensureDmPushTickets(createMigrator());
    }
    if (version >= 46) {
      await customStatement(createDraftLibraryIndexSql);
    }
  }

  Future<void> _replaceEventCacheV36(Migrator m) => transaction(() async {
    // An older build can lower user_version after this cache has already
    // been replaced and retired storage cleaned up. Index ownership survives
    // that rollback and prevents retiring the current index names again.
    final currentCache = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type='index' AND tbl_name='event' "
      "AND name='idx_event_verified_created_at_v36'",
    ).get();
    final alreadyRetired =
        currentCache.isNotEmpty ||
        await _tableExists(retiredEventCacheTable) ||
        await _tableExists(retiredVideoMetricsTable);
    if (!alreadyRetired) {
      // Rename metrics first so SQLite's FK rewrite stays with the retired
      // tables. Keep their indexes intact: freeing large B-trees is idle work.
      if (await _tableExists('video_metrics')) {
        await customStatement(
          'ALTER TABLE video_metrics RENAME TO $retiredVideoMetricsTable',
        );
      }
      if (await _tableExists('event')) {
        await customStatement(
          'ALTER TABLE event RENAME TO $retiredEventCacheTable',
        );
      }
    }
    if (!await _tableExists('event')) await m.createTable(nostrEvents);
    if (!await _tableExists('video_metrics')) await m.createTable(videoMetrics);
    for (final index in nostrEvents.indexes) {
      await m.createIndex(index);
    }
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_event_verified_created_at_v36 '
      'ON event (created_at DESC) WHERE signature_verified = 1',
    );
    await _createVideoMetricIndexes(useV36CacheIndexes: true);
  });

  Future<void> _repairSchemaV33(Migrator m) async {
    if (!(await _columnNames('event')).contains('signature_verified')) {
      await m.addColumn(nostrEvents, nostrEvents.signatureVerified);
    }
  }

  /// Creates or repairs the independent v25 dismissal store.
  Future<void> _repairConversationDismissals() async {
    if (!await _tableExists('conversation_dismissals')) {
      await createMigrator().createTable(conversationDismissals);
    }
    // Preserve dismissals made by the earlier v24 build. This also repairs a
    // current-version database whose independent marker table is missing.
    // Match runtime dismissal capture: include visible unowned legacy message
    // rows, but never rows assigned to a different account.
    await customStatement('''
      INSERT OR IGNORE INTO conversation_dismissals
        (conversation_id, owner_pubkey, boundary_timestamp, known_message_ids)
      SELECT c.id, c.owner_pubkey, COALESCE(c.last_message_timestamp, 0),
        COALESCE((SELECT json_group_array(d.id) FROM direct_messages d
          WHERE d.conversation_id = c.id
            AND (d.owner_pubkey = c.owner_pubkey OR d.owner_pubkey = ''
              OR d.owner_pubkey IS NULL)
            AND d.created_at >= COALESCE(c.last_message_timestamp, 0)), '[]')
      FROM conversations c WHERE c.is_dismissed = 1
    ''');
  }

  /// Owner-scopes the DM message and conversation keys (#6645).
  ///
  /// A NIP-17 group send seals ONE rumor for every recipient, so a device
  /// holding two local accounts in the same room receives distinct gift wraps
  /// that decrypt to an identical rumor id. Under the previous global keys the
  /// second account's `INSERT OR IGNORE` was a no-op and its copy was lost, and
  /// `conversations` was worse: the id is a hash of the participant set, so the
  /// second account's upsert took the row and the thread vanished from the
  /// first account's inbox.
  ///
  /// Two steps, in this order, and idempotent throughout:
  ///
  /// 1. Backfill `NULL` owners to `''`. This must precede the rebuild, because
  ///    the new column is NOT NULL. `''` is not a new concept — the
  ///    account-switch deletes have always treated `NULL` and `''` alike — and
  ///    it is what keeps legacy dedup working: SQLite compares NULLs as
  ///    *distinct* inside a unique constraint, so leaving the column nullable
  ///    would let two legacy rows sharing a rumor id both insert.
  /// 2. Rebuild both tables so the new composite primary key takes effect, then
  ///    recreate their indexes — SQLite's table-rebuild drops them with the old
  ///    table, and these are declared outside Drift's own index handling.
  /// Processed-wrap ledger rows are deliberately preserved. An unmatched row
  /// can represent a reaction, deletion, unsupported kind, tombstone-suppressed
  /// event, or collapsed protocol twin; v11 stored no outcome that would let a
  /// migration distinguish those legitimate terminal results from a stranded
  /// message. Absence of a message row is therefore not recovery evidence.
  Future<void> _migrateToV12OwnerScopedDmKeys([Migrator? migrator]) async {
    final m = migrator ?? createMigrator();

    await customStatement(
      "UPDATE direct_messages SET owner_pubkey = '' "
      'WHERE owner_pubkey IS NULL',
    );
    await customStatement(
      "UPDATE conversations SET owner_pubkey = '' "
      'WHERE owner_pubkey IS NULL',
    );

    final messageColumns = await _columnNames('direct_messages');
    await m.alterTable(
      TableMigration(
        directMessages,
        newColumns: [
          if (!messageColumns.contains('recipient_accepted_environment'))
            directMessages.recipientAcceptedEnvironment,
          if (!messageColumns.contains('held_deletion_wraps'))
            directMessages.heldDeletionWraps,
        ],
      ),
    );
    final conversationColumns = await _columnNames('conversations');
    await m.alterTable(
      TableMigration(
        conversations,
        newColumns: [
          if (!conversationColumns.contains('last_message_id'))
            conversations.lastMessageId,
          if (!conversationColumns.contains('is_dismissed'))
            conversations.isDismissed,
          if (!conversationColumns.contains('last_message_created_at'))
            conversations.lastMessageCreatedAt,
          if (!conversationColumns.contains('retained_message_ids'))
            conversations.retainedMessageIds,
        ],
      ),
    );

    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_dm_conversation_id '
      'ON direct_messages (conversation_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_dm_conversation_created '
      'ON direct_messages (conversation_id, created_at DESC)',
    );
    await customStatement(_dmGiftWrapIndexSql);
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_dm_sender '
      'ON direct_messages (sender_pubkey)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_dm_owner_pubkey '
      'ON direct_messages (owner_pubkey)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_dm_owner_conversation '
      'ON direct_messages (owner_pubkey, conversation_id, created_at DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_conversation_last_message '
      'ON conversations (last_message_timestamp DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_conversation_is_read '
      'ON conversations (is_read)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_conversation_owner_pubkey '
      'ON conversations (owner_pubkey)',
    );
  }

  /// Adds the durable delete-for-everyone columns to `direct_messages`.
  ///
  /// A soft-deleted own message now carries the kind-5 rumor it must still
  /// deliver, so an unconfirmed retraction survives a restart and is re-driven
  /// by the retry sweep instead of being dropped (#8165).
  Future<void> _repairSchemaV10() async {
    await _addColumnIfMissing(
      'direct_messages',
      'deletion_rumor_json',
      'TEXT NULL',
    );
    await _addColumnIfMissing(
      'direct_messages',
      'deletion_publish_status',
      'TEXT NULL',
    );
  }

  /// Adds the cross-protocol twin marker to stored DMs (#8211).
  ///
  /// Existing rows default to "no twin absorbed yet". That is the safe
  /// direction: at worst one already-collapsed row absorbs a second twin that
  /// will never arrive, whereas defaulting to collapsed would let a genuine
  /// duplicate through on every historical row.
  Future<void> _repairSchemaV11() async {
    await _addColumnIfMissing(
      'direct_messages',
      'twin_collapsed',
      'INTEGER NOT NULL DEFAULT 0 CHECK ("twin_collapsed" IN (0, 1))',
    );
  }

  /// Adds the two-phase reporting column to the queued view-event outbox.
  Future<void> _repairSchemaV8() async {
    await _addColumnIfMissing('pending_view_events', 'phase', 'TEXT NULL');
  }

  /// Adds the recording-build version to the queued view-event outbox
  /// (#9077).
  ///
  /// Existing rows stay NULL: nothing on a pre-v14 row says which build
  /// recorded it, and the replay path omits the `version` tag for those
  /// rather than attributing the view to the build that happens to replay it.
  Future<void> _repairSchemaV14() async {
    await _addColumnIfMissing(
      'pending_view_events',
      'app_version',
      'TEXT NULL',
    );
  }

  /// Adds the rejoin marker to removed-conversation tombstones (#10150).
  ///
  /// Creates the table when a damaged database lacks it. A conversation
  /// removed before v28 that a newer message has reopened since is on disk
  /// again: it counts as rejoined at its removal, so a group the user can see
  /// keeps receiving. One still removed stays NULL, so a group left before
  /// v28 stays left until the user writes in it.
  Future<void> _repairSchemaV28() async {
    if (!await _tableExists('removed_conversations')) {
      await createMigrator().createTable(removedConversations);
      return;
    }
    if ((await _columnNames('removed_conversations')).contains('rejoined_at')) {
      return;
    }
    await _addColumnIfMissing(
      'removed_conversations',
      'rejoined_at',
      'INTEGER NULL',
    );
    await customStatement('''
      UPDATE removed_conversations SET rejoined_at = removed_at
      WHERE EXISTS (
        SELECT 1 FROM conversations c
        WHERE c.id = removed_conversations.conversation_id
          AND c.owner_pubkey = removed_conversations.owner_pubkey
      )
    ''');
  }

  /// Adds the gift-wrap recipient set to the DM reaction queue (#7880).
  ///
  /// Existing rows stay NULL: nothing on a pre-v20 row says who it was for,
  /// and the repository establishes that before the row is sent again rather
  /// than guessing.
  Future<void> _repairSchemaV20() async {
    await _addColumnIfMissing(
      'dm_message_reactions',
      'recipient_pubkeys',
      'TEXT NULL',
    );
  }

  /// Adds the record of the wraps relays hold of a DM reaction, its removal,
  /// or a delete-for-everyone, per member (#10012).
  ///
  /// Existing rows stay NULL: an attempt before v31 recorded nothing, so its
  /// next retry wraps the rumor again for every member, as every retry did
  /// before. A versioned step only, outside the guarded `beforeOpen`
  /// recovery: that path is not extended for new columns (MIGRATIONS.md).
  Future<void> _repairSchemaV31() async {
    for (final (table, column) in _v31HeldWrapColumns) {
      await _addColumnIfMissing(table, column, 'TEXT NULL');
    }
  }

  /// Makes the DM gift-wrap dedup per account instead of per device (#6645).
  ///
  /// v12 keyed the message rows by account but left `gift_wrap_id` unique
  /// across the device, and the processed-wrap ledger was keyed by the id
  /// alone. An account whose message shares a wrap id with another local
  /// account's row (the sender's outgoing row holds the recipient's wrap id, a
  /// kind-4 id is shared by both ends) lost its copy, or could not remember
  /// that it had already merged a dual-sent kind 4 into its NIP-17 copy and
  /// stored it a second time.
  ///
  /// Both new keys only admit rows the old ones refused, so no stored row can
  /// violate them. The message index shares its name with the old one, so
  /// `CREATE ... IF NOT EXISTS` alone would keep it. The ledger is rebuilt for
  /// its new primary key: a NULL owner becomes `''` first, because the column
  /// is NOT NULL and a NULL cannot take part in a key. A versioned step only,
  /// outside the guarded `beforeOpen` recovery.
  Future<void> _migrateToV32OwnerScopedDedup(Migrator m) async {
    await customStatement('DROP INDEX IF EXISTS idx_dm_gift_wrap_id');
    await customStatement(_dmGiftWrapIndexSql);

    if (!await _tableExists('processed_gift_wraps')) {
      await m.createTable(processedGiftWraps);
      return;
    }
    await customStatement(
      "UPDATE processed_gift_wraps SET owner_pubkey = '' "
      'WHERE owner_pubkey IS NULL',
    );
    await m.alterTable(
      TableMigration(
        processedGiftWraps,
        newColumns: [
          if (!(await _columnNames(
            'processed_gift_wraps',
          )).contains('verified_message_id'))
            processedGiftWraps.verifiedMessageId,
        ],
      ),
    );
  }

  /// Drops the v31 columns again from a database opened at an earlier
  /// [version], which only a migration test does: the v12 rebuild and the
  /// legacy normalization create both tables from their current shape.
  Future<void> _withholdV31Columns(int version) async {
    if (version >= 31) return;
    for (final (table, column) in _v31HeldWrapColumns) {
      if ((await _columnNames(table)).contains(column)) {
        await customStatement('ALTER TABLE $table DROP COLUMN $column');
      }
    }
  }

  /// Drops the v34 columns again from a database opened at an earlier
  /// [version], which only a migration test does; see [_withholdV31Columns].
  Future<void> _withholdV34Columns(int version) async {
    if (version >= 34) return;
    for (final (table, column) in _v34Columns) {
      if ((await _columnNames(table)).contains(column)) {
        await customStatement('ALTER TABLE $table DROP COLUMN $column');
      }
    }
  }

  /// Adds each column below from its schema version on, or drops it again
  /// from a database opened at an earlier [version] (only a migration test
  /// does); see [_withholdV31Columns].
  Future<void> _migrateVersionedColumns(int version) async {
    const columns = [
      (37, 'direct_messages', 'recipient_accepted_environment', 'TEXT NULL'),
      (
        37,
        'outgoing_dms',
        'skip_nip04_fallback',
        'INTEGER NOT NULL DEFAULT 0 CHECK (skip_nip04_fallback IN (0, 1))',
      ),
      (
        38,
        'outgoing_dms',
        'is_video_share',
        'INTEGER NOT NULL DEFAULT 0 CHECK (is_video_share IN (0, 1))',
      ),
      (40, 'conversations', 'last_message_id', 'TEXT NULL'),
      (41, 'pending_view_events', 'credited_loops', 'REAL NULL'),
      (44, 'outgoing_dms', 'unconfirmed_self_wrap_json', 'TEXT NULL'),
    ];
    for (final (added, table, column, definition) in columns) {
      // A historical target may not own this table yet, and a damaged
      // database may have lost it. The v42 upgrade repairs a lost table
      // after this step, and the repair runs this step again.
      if (!await _tableExists(table)) continue;
      if (version >= added) {
        await _addColumnIfMissing(table, column, definition);
      } else if ((await _columnNames(table)).contains(column)) {
        // Rebuilds use today's table definitions on historical upgrades.
        await customStatement('ALTER TABLE $table DROP COLUMN $column');
      }
    }
  }

  // Older targets can create this table from its current Drift definition.
  Future<void> _withholdV39Columns(int version) async {
    if (version < 39 &&
        (await _columnNames(
          'processed_gift_wraps',
        )).contains('verified_message_id')) {
      await customStatement(
        'ALTER TABLE processed_gift_wraps DROP COLUMN verified_message_id',
      );
    }
  }

  Future<void> _ensureDmPushTickets(Migrator migrator) async {
    await _migrateDmNotifyBinding(migrator);
    if (!await _tableExists('dm_push_ticket_revocations')) {
      await migrator.createTable(dmPushTicketRevocations);
    }
    if (!await _tableExists('dm_notify_requests')) {
      await migrator.createTable(dmNotifyRequests);
    }
    final handoffColumns = await _columnNames('dm_push_ticket_handoffs');
    if (handoffColumns.isEmpty) {
      await migrator.createTable(dmPushTicketHandoffs);
    } else {
      // Development builds added these columns at different points in v42.
      for (final column in [
        dmPushTicketHandoffs.firstQueuedAt,
        dmPushTicketHandoffs.revocationCheckSince,
        dmPushTicketHandoffs.hardRevokedThrough,
      ]) {
        if (!handoffColumns.contains(column.$name)) {
          await migrator.addColumn(dmPushTicketHandoffs, column);
        }
      }
    }
  }

  /// Old development v42 proofs record the URL the sender signed, but cannot
  /// establish that the ticket issuer authorized it. The column marks the
  /// cutover: commit it together with removal of those retry credentials.
  Future<void> _migrateDmNotifyBinding(Migrator migrator) => transaction(
    () async {
      // An earlier v42 outbox predates ACK deadlines. A previous open may
      // already have committed the binding cutover while leaving it that way.
      final requestColumns = await _columnNames('dm_notify_requests');
      if (requestColumns.isNotEmpty &&
          !requestColumns.contains('ack_watch_until')) {
        await migrator.addColumn(
          dmNotifyRequests,
          dmNotifyRequests.ackWatchUntil,
        );
      }
      // PRAGMA table_info returns no columns if salvage lost the marker table.
      final columns = await _columnNames('dm_push_tickets');
      if (!columns.contains('notify_url') && requestColumns.isNotEmpty) {
        await customStatement('DELETE FROM dm_notify_requests');
      }
      if (columns.isEmpty) {
        await migrator.createTable(dmPushTicketEntries);
        return;
      }
      if (!columns.contains('notify_url')) {
        await migrator.addColumn(
          dmPushTicketEntries,
          dmPushTicketEntries.notifyUrl,
        );
      }
      if (!columns.contains('earliest_rumor_created_at')) {
        await migrator.addColumn(
          dmPushTicketEntries,
          dmPushTicketEntries.earliestRumorCreatedAt,
        );
      }
      if (!columns.contains('locally_minted')) {
        await migrator.addColumn(
          dmPushTicketEntries,
          dmPushTicketEntries.locallyMinted,
        );
      }
    },
  );

  Future<void> _ensureProcessedGiftWraps(Migrator migrator) async {
    if (!await _tableExists('processed_gift_wraps')) {
      await migrator.createTable(processedGiftWraps);
      return;
    }
    await _addColumnIfMissing(
      'processed_gift_wraps',
      'verified_message_id',
      'TEXT NULL',
    );
  }

  Future<void> _ensurePendingViewEvents(Migrator migrator) async {
    if (!await _tableExists('pending_view_events')) {
      await migrator.createTable(pendingViewEvents);
    }
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_pending_view_events_user_status
      ON pending_view_events (user_pubkey, status)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_pending_view_events_created_at
      ON pending_view_events (created_at)
    ''');
  }

  Future<void> _repairSchemaV3() async {
    await _addColumnIfMissing(
      'profile_statistics',
      'follower_counts_updated_at',
      'INTEGER NULL',
    );
    await _backfillFollowerCountTimestamps();
  }

  /// Adds the queued view-event `d` tag column and recovers stuck rows.
  ///
  /// Pre-v4 rows stored a parsed `d` tag only as `video_vine_id`. Copying it
  /// when it is not the event-id fallback lets the stuck backlog publish
  /// (#7169); true nulls stay null so a vine_id-only row cannot mint an
  /// `a` tag.
  Future<void> _repairSchemaV5() async {
    await _addColumnIfMissing(
      'pending_view_events',
      'video_addressable_d_tag',
      'TEXT NULL',
    );
    await customStatement('''
      UPDATE pending_view_events
      SET video_addressable_d_tag = video_vine_id
      WHERE video_addressable_d_tag IS NULL
        AND video_vine_id IS NOT NULL
        AND video_vine_id != ''
        AND video_vine_id != video_id
    ''');
  }

  Future<void> _repairSchemaV6() async {
    await _addColumnIfMissing(
      'pending_view_events',
      'video_event_kind',
      'INTEGER NULL',
    );
  }

  /// Anchors pre-v3 follower counts to the time they were written.
  ///
  /// Rows that predate `follower_counts_updated_at` carry counts with a NULL
  /// timestamp. Backfilling during the v3 upgrade gives the follower freshness
  /// clock a stable anchor without running an UPDATE on every database open.
  Future<void> _backfillFollowerCountTimestamps() async {
    await customStatement(
      'UPDATE profile_statistics '
      'SET follower_counts_updated_at = cached_at '
      'WHERE follower_counts_updated_at IS NULL '
      'AND (follower_count IS NOT NULL OR following_count IS NOT NULL)',
    );
  }

  /// Adds the v4 entities: user-created clip categories and the clip
  /// archive marker.
  Future<void> _migrateToV4ClipCategories(Migrator m) async {
    if (!await _tableExists('clip_categories')) {
      await m.createTable(clipCategories);
    }

    final clipColumns = await _columnNames('clips');
    if (!clipColumns.contains('category_id')) {
      await m.addColumn(clips, clips.categoryId);
    }
    if (!clipColumns.contains('archived_at')) {
      await m.addColumn(clips, clips.archivedAt);
    }
    await _createClipCategoryIndexes();
  }

  Future<void> _createClipCategoriesTableIfMissing() async {
    await customStatement('''
      CREATE TABLE IF NOT EXISTS clip_categories (
        id TEXT NOT NULL,
        name TEXT NOT NULL,
        order_index INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        owner_pubkey TEXT NULL,
        PRIMARY KEY (id)
      )
    ''');
  }

  /// Creates the indexes backing category lookups. Kept out of
  /// [_migrateToV4ClipCategories] so `onCreate` — which builds the tables
  /// through `createAll` rather than the migration steps — gets them too.
  Future<void> _createClipCategoryIndexes() async {
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_clip_category_id
      ON clips (category_id)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_clip_category_owner_pubkey
      ON clip_categories (owner_pubkey)
    ''');
  }

  /// Creates the `personal_events` indexes (#6986).
  ///
  /// Kept beside the table's `@TableIndex.sql` annotations, which Drift uses
  /// for `createAll()` on a fresh install but not for `createTable()` during
  /// an upgrade.
  Future<void> _createPersonalEventIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS '
      'idx_personal_events_pubkey_kind_created_at '
      'ON personal_events (pubkey, kind, created_at DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_personal_events_pubkey_created_at '
      'ON personal_events (pubkey, created_at DESC)',
    );
  }

  /// Creates the `saved_caption_styles` indexes (#7742).
  ///
  /// Kept beside the table's `@TableIndex.sql` annotation for the same reason
  /// as [_createPersonalEventIndexes]: `createAll()` honours the annotation on
  /// a fresh install, `createTable()` during an upgrade does not.
  Future<void> _createSavedCaptionStyleIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_saved_caption_style_owner_pubkey '
      'ON saved_caption_styles (owner_pubkey)',
    );
  }

  /// Creates the `saved_title_styles` indexes (#7742), for the same reason as
  /// [_createSavedCaptionStyleIndexes].
  Future<void> _createSavedTitleStyleIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_saved_title_style_owner_pubkey '
      'ON saved_title_styles (owner_pubkey)',
    );
  }

  /// Creates the `saved_effect_styles` indexes (#11695), for the same reason
  /// as [_createSavedCaptionStyleIndexes].
  Future<void> _createSavedEffectStyleIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_saved_effect_style_owner_pubkey '
      'ON saved_effect_styles (owner_pubkey)',
    );
  }

  /// Creates the `scheduled_posts` index (#3538), for the same reason as
  /// [_createSavedCaptionStyleIndexes].
  Future<void> _createScheduledPostIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_scheduled_posts_owner_status '
      'ON scheduled_posts (owner_pubkey, status)',
    );
  }

  /// Drops the `hashtag_stats` table and its index (#9582).
  ///
  /// The table was Drift-only scaffolding nothing ever wrote to:
  /// `HashtagStatsDao.upsertHashtag`/`upsertBatch` — its only writers — had
  /// zero callers outside this package's own tests, so there is no data to
  /// preserve.
  ///
  /// Uses `m.deleteTable` by name rather than `m.drop`: the `HashtagStats`
  /// Dart table class is deleted in this same change, so there is no
  /// `DatabaseSchemaEntity` left to pass a typed reference to. The explicit
  /// `DROP INDEX` documents that `idx_hashtag_video_count` is gone too — not
  /// load-bearing, since SQLite already drops a table's indexes when the
  /// table itself is dropped.
  Future<void> _dropHashtagStats(Migrator m) async {
    await customStatement('DROP INDEX IF EXISTS idx_hashtag_video_count');
    await m.deleteTable('hashtag_stats');
  }

  /// Creates all indexes consolidated from explicit `List<Index>` getters.
  ///
  /// The `List<Index> get indexes` getters these replace were never read by
  /// Drift, so none of these indexes exist on any shipped database (#7040).
  /// v7 moves the definitions into `@TableIndex.sql()` annotations, which
  /// `createAll` honours; this backfills them for every database that already
  /// exists.
  Future<void> _createVideoMetricIndexes({
    required bool useV36CacheIndexes,
  }) async {
    final suffix = useV36CacheIndexes ? '_v36' : '';
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_metrics_loop_count$suffix '
      'ON video_metrics (loop_count)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_metrics_likes$suffix '
      'ON video_metrics (likes)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_metrics_views$suffix '
      'ON video_metrics (views)',
    );
  }

  Future<void> _createConsolidatedIndexes({
    bool useV36CacheIndexes = true,
  }) async {
    await _createVideoMetricIndexes(useV36CacheIndexes: useV36CacheIndexes);

    // HashtagStats indices. Table dropped at v19 (#9582); guarded because
    // this backfill also re-runs from beforeOpen's damaged-database recovery
    // path on an already-current database, where the table no longer exists.
    if (await _tableExists('hashtag_stats')) {
      await customStatement(
        'CREATE INDEX IF NOT EXISTS idx_hashtag_video_count '
        'ON hashtag_stats (video_count DESC)',
      );
    }

    // Notifications indices
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_notification_timestamp '
      'ON notifications (timestamp DESC)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_notification_is_read '
      'ON notifications (is_read)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_notification_owner_timestamp '
      'ON notifications (owner_pubkey, timestamp DESC)',
    );

    // PendingUploads indices
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_pending_upload_status '
      'ON pending_uploads (status)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_pending_upload_created '
      'ON pending_uploads (created_at DESC)',
    );

    // PersonalReactions indices
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_personal_reactions_user '
      'ON personal_reactions (user_pubkey)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_personal_reactions_reaction_id '
      'ON personal_reactions (reaction_event_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_personal_reactions_addressable_id '
      'ON personal_reactions (addressable_id)',
    );

    // PersonalReposts indices
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_personal_reposts_user '
      'ON personal_reposts (user_pubkey)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_personal_reposts_repost_id '
      'ON personal_reposts (repost_event_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS idx_personal_reposts_user_created '
      'ON personal_reposts (user_pubkey, created_at DESC)',
    );
  }

  /// Normalizes all historical schema drift from version 1 to version 2.
  ///
  /// Before v2, new tables, columns, indexes, and data backfills were added
  /// through startup repair SQL while the Drift user-version stayed at 1. All
  /// shipped legacy databases therefore report version 1 regardless of which
  /// subset of this schema they already have. This idempotent migration brings
  /// those databases to the current schema before Drift records version 2.
  Future<void> _normalizeLegacyV1Schema({
    bool useV36CacheIndexes = true,
  }) async {
    final eventIndexSuffix = useV36CacheIndexes ? '_v36' : '';
    // Check if personal_reposts table exists, create if missing
    final repostsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='personal_reposts'",
    ).get();

    if (repostsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE personal_reposts (
          addressable_id TEXT NOT NULL,
          repost_event_id TEXT NOT NULL,
          original_author_pubkey TEXT NOT NULL,
          user_pubkey TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          PRIMARY KEY (addressable_id, user_pubkey)
        )
      ''');
    }

    // Check if nip05_verifications table exists, create if missing
    final nip05Result = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='nip05_verifications'",
    ).get();

    if (nip05Result.isEmpty) {
      await customStatement('''
        CREATE TABLE nip05_verifications (
          pubkey TEXT NOT NULL PRIMARY KEY,
          nip05 TEXT NOT NULL,
          status TEXT NOT NULL,
          verified_at INTEGER NOT NULL,
          expires_at INTEGER NOT NULL
        )
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_nip05_expires_at
        ON nip05_verifications (expires_at)
      ''');
    }

    // Check if pending_actions table exists, create if missing
    final pendingActionsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='pending_actions'",
    ).get();

    if (pendingActionsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE pending_actions (
          id TEXT NOT NULL PRIMARY KEY,
          type TEXT NOT NULL,
          target_id TEXT NOT NULL,
          author_pubkey TEXT,
          addressable_id TEXT,
          target_kind INTEGER,
          status TEXT NOT NULL,
          user_pubkey TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          retry_count INTEGER NOT NULL DEFAULT 0,
          last_error TEXT,
          last_attempt_at INTEGER
        )
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_pending_action_status
        ON pending_actions (status)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_pending_action_user
        ON pending_actions (user_pubkey)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_pending_action_user_status
        ON pending_actions (user_pubkey, status)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_pending_action_created
        ON pending_actions (created_at)
      ''');
    }

    // Check if drafts table exists, create if missing
    final draftsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='drafts'",
    ).get();

    if (draftsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE drafts (
          id TEXT NOT NULL PRIMARY KEY,
          title TEXT NOT NULL DEFAULT '',
          description TEXT NOT NULL DEFAULT '',
          publish_status TEXT NOT NULL DEFAULT 'draft',
          publish_attempts INTEGER NOT NULL DEFAULT 0,
          publish_error TEXT,
          created_at INTEGER NOT NULL,
          last_modified INTEGER NOT NULL,
          data TEXT NOT NULL
        )
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_draft_publish_status
        ON drafts (publish_status)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_draft_last_modified
        ON drafts (last_modified DESC)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_draft_created_at
        ON drafts (created_at DESC)
      ''');
    }

    // Check if clips table exists, create if missing
    final clipsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='clips'",
    ).get();

    if (clipsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE clips (
          id TEXT NOT NULL PRIMARY KEY,
          draft_id TEXT,
          order_index INTEGER NOT NULL DEFAULT 0,
          duration_ms INTEGER NOT NULL,
          recorded_at INTEGER NOT NULL,
          data TEXT NOT NULL,
          FOREIGN KEY (draft_id) REFERENCES drafts(id) ON DELETE CASCADE
        )
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_clip_draft_id
        ON clips (draft_id)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_clip_draft_order
        ON clips (draft_id, order_index)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_clip_recorded_at
        ON clips (recorded_at DESC)
      ''');
    }

    // Create partial index unconditionally (for new and existing databases)
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_clip_library
      ON clips (draft_id) WHERE draft_id IS NULL
    ''');

    // Add file_path / thumbnail_path columns to clips (if missing)
    await _addColumnIfMissing('clips', 'file_path', 'TEXT');
    await _addColumnIfMissing('clips', 'thumbnail_path', 'TEXT');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_clip_file_path
      ON clips (file_path)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_clip_thumbnail_path
      ON clips (thumbnail_path)
    ''');

    // Add indexed draft-owned file reference columns (if missing)
    await _addColumnIfMissing('drafts', 'rendered_file_path', 'TEXT');
    await _addColumnIfMissing('drafts', 'rendered_thumbnail_path', 'TEXT');
    await _addColumnIfMissing('drafts', 'custom_thumbnail_path', 'TEXT');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_draft_rendered_file_path
      ON drafts (rendered_file_path)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_draft_rendered_thumbnail_path
      ON drafts (rendered_thumbnail_path)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_draft_custom_thumbnail_path
      ON drafts (custom_thumbnail_path)
    ''');

    // Add owner_pubkey columns for multi-account isolation
    await _addColumnIfMissing('drafts', 'owner_pubkey', 'TEXT');
    await _addColumnIfMissing('clips', 'owner_pubkey', 'TEXT');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_draft_owner_pubkey
      ON drafts (owner_pubkey)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_clip_owner_pubkey
      ON clips (owner_pubkey)
    ''');

    // Notifications are viewer-scoped but shipped without an owner column,
    // so every signed-in account read one shared inbox. Existing rows stay
    // NULL and are claimed by the next session setup, matching drafts/clips.
    await _addColumnIfMissing('notifications', 'owner_pubkey', 'TEXT');
    await _ensureNotificationsCompositePrimaryKey();
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_notification_owner_timestamp
      ON notifications (owner_pubkey, timestamp DESC)
    ''');

    // Soft-delete marker for clip trash bin. NULL = active; non-NULL =
    // trashed at that timestamp. Purged after the retention window.
    await _addColumnIfMissing('clips', 'deleted_at', 'INTEGER');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_clip_deleted_at
      ON clips (deleted_at)
    ''');

    await _addColumnIfMissing('clips', 'category_id', 'TEXT NULL');
    await _addColumnIfMissing('clips', 'archived_at', 'INTEGER NULL');
    await _createClipCategoriesTableIfMissing();
    await _createClipCategoryIndexes();

    // Check if direct_messages table exists, create if missing
    final dmResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='direct_messages'",
    ).get();

    if (dmResult.isEmpty) {
      await customStatement('''
        CREATE TABLE direct_messages (
          id TEXT NOT NULL PRIMARY KEY,
          conversation_id TEXT NOT NULL,
          sender_pubkey TEXT NOT NULL,
          content TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          reply_to_id TEXT,
          gift_wrap_id TEXT NOT NULL,
          subject TEXT,
          tags_json TEXT,
          message_kind INTEGER NOT NULL DEFAULT 14,
          file_type TEXT,
          encryption_algorithm TEXT,
          decryption_key TEXT,
          decryption_nonce TEXT,
          file_hash TEXT,
          original_file_hash TEXT,
          file_size INTEGER,
          dimensions TEXT,
          blurhash TEXT,
          thumbnail_url TEXT
        )
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_dm_conversation_id
        ON direct_messages (conversation_id)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_dm_conversation_created
        ON direct_messages (conversation_id, created_at DESC)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_dm_sender
        ON direct_messages (sender_pubkey)
      ''');
    }

    // Add Kind 15 file metadata columns to direct_messages (if missing)
    await _addColumnIfMissing(
      'direct_messages',
      'message_kind',
      'INTEGER NOT NULL DEFAULT 14',
    );
    await _addColumnIfMissing('direct_messages', 'file_type', 'TEXT');
    await _addColumnIfMissing(
      'direct_messages',
      'encryption_algorithm',
      'TEXT',
    );
    await _addColumnIfMissing('direct_messages', 'decryption_key', 'TEXT');
    await _addColumnIfMissing('direct_messages', 'decryption_nonce', 'TEXT');
    await _addColumnIfMissing('direct_messages', 'file_hash', 'TEXT');
    await _addColumnIfMissing('direct_messages', 'original_file_hash', 'TEXT');
    await _addColumnIfMissing('direct_messages', 'file_size', 'INTEGER');
    await _addColumnIfMissing('direct_messages', 'dimensions', 'TEXT');
    await _addColumnIfMissing('direct_messages', 'blurhash', 'TEXT');
    await _addColumnIfMissing('direct_messages', 'thumbnail_url', 'TEXT');
    await _addColumnIfMissing('direct_messages', 'tags_json', 'TEXT');

    // Check if conversations table exists, create if missing
    final convResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='conversations'",
    ).get();

    if (convResult.isEmpty) {
      await customStatement('''
        CREATE TABLE conversations (
          id TEXT NOT NULL PRIMARY KEY,
          participant_pubkeys TEXT NOT NULL,
          is_group INTEGER NOT NULL DEFAULT 0,
          last_message_content TEXT,
          last_message_timestamp INTEGER,
          last_message_sender_pubkey TEXT,
          subject TEXT,
          is_read INTEGER NOT NULL DEFAULT 1,
          current_user_has_sent INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL
        )
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_conversation_last_message
        ON conversations (last_message_timestamp DESC)
      ''');
      await customStatement('''
        CREATE INDEX IF NOT EXISTS idx_conversation_is_read
        ON conversations (is_read)
      ''');
    }

    // Add current_user_has_sent column to existing conversations tables.
    await _addColumnIfMissing(
      'conversations',
      'current_user_has_sent',
      'INTEGER NOT NULL DEFAULT 0',
    );

    // Add owner_pubkey columns for multi-account DM isolation
    await _addColumnIfMissing('direct_messages', 'owner_pubkey', 'TEXT');
    await _addColumnIfMissing('conversations', 'owner_pubkey', 'TEXT');

    // Add dm_protocol column for NIP-04/NIP-17 protocol tracking
    await _addColumnIfMissing('conversations', 'dm_protocol', 'TEXT');

    // Add last_read_timestamp read cursor for cross-device read-state sync
    // (#4977). Backfill already-read rows once so the upgrade doesn't surface
    // a one-time unread bump. The WHERE clause makes it self-idempotent: once
    // a row has a non-null cursor (set here or by markAsRead) it is skipped on
    // subsequent launches.
    await _addColumnIfMissing(
      'conversations',
      'last_read_timestamp',
      'INTEGER',
    );
    await customStatement(
      'UPDATE conversations SET last_read_timestamp = last_message_timestamp '
      'WHERE last_read_timestamp IS NULL AND is_read = 1 '
      'AND last_message_timestamp IS NOT NULL',
    );

    // Add is_deleted column for NIP-09 kind 5 soft-delete support
    await _addColumnIfMissing(
      'direct_messages',
      'is_deleted',
      'INTEGER NOT NULL DEFAULT 0',
    );
    // Created only here, never with the legacy table above: that table has no
    // owner_pubkey until the column is added, and an index made earlier would
    // be the old device-wide one, which `IF NOT EXISTS` then keeps.
    await customStatement(_dmGiftWrapIndexSql);
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_dm_owner_pubkey
      ON direct_messages (owner_pubkey)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_dm_owner_conversation
      ON direct_messages (owner_pubkey, conversation_id, created_at DESC)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_conversation_owner_pubkey
      ON conversations (owner_pubkey)
    ''');

    // Check if outgoing_dms table exists, create if missing.
    // Added for #3909 (durable outgoing-DM queue + self-wrap retry).
    final outgoingDmsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='outgoing_dms'",
    ).get();

    if (outgoingDmsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE outgoing_dms (
          id TEXT NOT NULL PRIMARY KEY,
          conversation_id TEXT NOT NULL,
          recipient_pubkey TEXT NOT NULL,
          content TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          rumor_event_json TEXT NOT NULL,
          message_kind INTEGER NOT NULL DEFAULT 14,
          reply_to_id TEXT,
          recipient_wrap_status TEXT NOT NULL,
          self_wrap_status TEXT NOT NULL,
          recipient_wrap_event_id TEXT,
          self_wrap_event_id TEXT,
          retry_count INTEGER NOT NULL DEFAULT 0,
          recipient_wrap_last_error TEXT,
          self_wrap_last_error TEXT,
          last_attempt_at INTEGER,
          queued_at INTEGER NOT NULL,
          owner_pubkey TEXT NOT NULL
        )
      ''');
    }
    // Create indexes unconditionally (for new and existing databases).
    // Drift's `m.createAll()` doesn't register the `List<Index> get
    // indexes` getter on `OutgoingDms` (the project doesn't wire them
    // through `@DriftDatabase(indexes: ...)`), so a Drift-created fresh
    // install would otherwise have the table but none of its indexes,
    // and `getRetryableForOwner` / `getStillPendingForOwner` would fall
    // back to a full table scan. Hoisting the CREATE INDEX statements
    // outside the "if table missing" block makes the runtime path the
    // single source of truth for the index set on both new and existing
    // databases — and makes the fresh-install vs runtime-create paths
    // emit identical schemas, which the schema-parity test in
    // `app_database_test.dart` pins.
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_outgoing_dms_owner_conversation
      ON outgoing_dms (owner_pubkey, conversation_id, created_at DESC)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_outgoing_dms_owner_recipient_status
      ON outgoing_dms (owner_pubkey, recipient_wrap_status)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_outgoing_dms_owner_self_status
      ON outgoing_dms (owner_pubkey, self_wrap_status)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_outgoing_dms_queued_at
      ON outgoing_dms (queued_at)
    ''');

    // Check if pending_profile_saves table exists, create if missing.
    // Added for #3161 (durable profile/username save + background re-drive).
    // Column order/types/defaults must match Drift's
    // `m.createAll()` output (pinned by the pending_profile_saves schema-parity
    // test in app_database_test.dart): bool → INTEGER DEFAULT 0 with a
    // CHECK (x IN (0,1)); DateTime columns → INTEGER (seconds codec).
    final pendingProfileSavesResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='pending_profile_saves'",
    ).get();

    if (pendingProfileSavesResult.isEmpty) {
      await customStatement('''
        CREATE TABLE pending_profile_saves (
          user_pubkey TEXT NOT NULL PRIMARY KEY,
          payload_json TEXT NOT NULL,
          claim_confirmed INTEGER NOT NULL DEFAULT 0 CHECK ("claim_confirmed" IN (0, 1)),
          status TEXT NOT NULL DEFAULT 'pending',
          retry_count INTEGER NOT NULL DEFAULT 0,
          last_attempt_at INTEGER,
          queued_at INTEGER NOT NULL,
          last_error TEXT,
          generation TEXT NOT NULL DEFAULT ''
        )
      ''');
    }

    // Check if dm_message_reactions table exists, create if missing.
    // Added for #4633 (DM emoji reactions).
    final dmReactionsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='dm_message_reactions'",
    ).get();

    if (dmReactionsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE dm_message_reactions (
          id TEXT NOT NULL,
          conversation_id TEXT NOT NULL,
          target_message_id TEXT NOT NULL,
          target_message_author TEXT NOT NULL,
          reactor_pubkey TEXT NOT NULL,
          emoji TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          gift_wrap_id TEXT,
          owner_pubkey TEXT NOT NULL,
          is_deleted INTEGER NOT NULL DEFAULT 0,
          rumor_event_json TEXT,
          publish_status TEXT,
          recipient_pubkeys TEXT,
          held_reaction_wraps TEXT,
          held_removal_wraps TEXT,
          PRIMARY KEY (id, owner_pubkey)
        )
      ''');
    }
    // Create indexes unconditionally so the runtime path matches Drift's
    // m.createAll() output (the dm_message_reactions schema-parity test in
    // app_database_test.dart pins this).
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_dm_reactions_target_live
      ON dm_message_reactions (conversation_id, target_message_id)
      WHERE is_deleted = 0
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_dm_reactions_reactor
      ON dm_message_reactions (target_message_id, reactor_pubkey)
      WHERE is_deleted = 0
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_dm_reactions_owner_created
      ON dm_message_reactions (owner_pubkey, created_at)
    ''');

    // Cap-at-one storage invariant (#5419): at most one LIVE reaction per
    // (target_message_id, reactor_pubkey, owner_pubkey). The dedup UPDATE
    // MUST run before CREATE UNIQUE INDEX — SQLite refuses to build a unique
    // index over rows that already violate it. It soft-deletes every live row
    // that has a strictly-newer live sibling in its tuple, keeping the single
    // MAX(created_at, id) row. The created_at half matches the read-side
    // DmReactionsRepository._collapsePerReactor keep-rule; the id tie-break is
    // an extra deterministic guard the read side lacks, and only diverges on
    // equal-created_at distinct ids — impossible once the unique index caps
    // each tuple to one live row. The statement is idempotent: once converged
    // (and once the unique index self-enforces) no row has a newer sibling, so
    // subsequent startups match nothing.
    await customStatement('''
      UPDATE dm_message_reactions
      SET is_deleted = 1
      WHERE is_deleted = 0
        AND EXISTS (
          SELECT 1 FROM dm_message_reactions AS newer
          WHERE newer.target_message_id = dm_message_reactions.target_message_id
            AND newer.reactor_pubkey = dm_message_reactions.reactor_pubkey
            AND newer.owner_pubkey = dm_message_reactions.owner_pubkey
            AND newer.is_deleted = 0
            AND (newer.created_at > dm_message_reactions.created_at
              OR (newer.created_at = dm_message_reactions.created_at
                  AND newer.id > dm_message_reactions.id))
        )
    ''');
    await customStatement('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_dm_reactions_unique_live
      ON dm_message_reactions (target_message_id, reactor_pubkey, owner_pubkey)
      WHERE is_deleted = 0
    ''');

    await _ensurePendingViewEvents(createMigrator());

    final pendingReportsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='pending_reports'",
    ).get();

    if (pendingReportsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE pending_reports (
          report_id TEXT NOT NULL,
          user_pubkey TEXT NOT NULL,
          event_json TEXT NOT NULL,
          target_relays TEXT NULL,
          zendesk_payload TEXT NOT NULL,
          moderation_payload TEXT NULL,
          moderation_status TEXT NOT NULL DEFAULT 'done',
          moderation_attempts INTEGER NOT NULL DEFAULT 0,
          relay_status TEXT NOT NULL,
          zendesk_status TEXT NOT NULL,
          relay_attempts INTEGER NOT NULL DEFAULT 0,
          zendesk_attempts INTEGER NOT NULL DEFAULT 0,
          last_error TEXT NULL,
          last_attempt_at INTEGER NULL,
          created_at INTEGER NOT NULL,
          PRIMARY KEY (report_id)
        )
      ''');
    }

    await _addColumnIfMissing(
      'pending_reports',
      'moderation_payload',
      'TEXT NULL',
    );
    await _addColumnIfMissing(
      'pending_reports',
      'moderation_status',
      "TEXT NOT NULL DEFAULT 'done'",
    );
    await _addColumnIfMissing(
      'pending_reports',
      'moderation_attempts',
      'INTEGER NOT NULL DEFAULT 0',
    );

    final pendingProductEventsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='pending_product_events'",
    ).get();

    if (pendingProductEventsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE pending_product_events (
          id TEXT NOT NULL PRIMARY KEY,
          event_name TEXT NOT NULL,
          payload_json TEXT NOT NULL,
          status TEXT NOT NULL,
          attempt_count INTEGER NOT NULL DEFAULT 0,
          next_attempt_at INTEGER,
          last_error TEXT,
          created_at INTEGER NOT NULL
        )
      ''');
    }
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_pending_product_events_status_next_attempt
      ON pending_product_events (status, next_attempt_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_pending_product_events_created_at
      ON pending_product_events (created_at)
    ''');
    // Owner scoping so the flush only publishes the current account's queued
    // events (see PendingProductEvents.ownerPubkey). Legacy rows stay NULL.
    await _addColumnIfMissing('pending_product_events', 'owner_pubkey', 'TEXT');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_pending_product_events_owner
      ON pending_product_events (owner_pubkey, status, next_attempt_at)
    ''');

    // Check if pending_gift_wraps table exists, create if missing.
    // Added for #5202 (durable failed-decrypt gift-wrap retry queue).
    final pendingGiftWrapsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='pending_gift_wraps'",
    ).get();

    if (pendingGiftWrapsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE pending_gift_wraps (
          gift_wrap_id TEXT NOT NULL,
          owner_pubkey TEXT NOT NULL,
          raw_json TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          attempts INTEGER NOT NULL DEFAULT 0,
          last_attempt_at INTEGER,
          PRIMARY KEY (gift_wrap_id, owner_pubkey)
        )
      ''');
    }
    // Create the index unconditionally so the runtime path matches Drift's
    // m.createAll() output (the schema-parity test pins this).
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_pending_gift_wraps_owner_attempts
      ON pending_gift_wraps (owner_pubkey, attempts)
    ''');

    // Recreate a missing ledger from the current Drift schema. Older rows
    // without a verified alias remain terminal dedup evidence.
    await _ensureProcessedGiftWraps(createMigrator());

    // Check if identity_events table exists, create if missing.
    // Added for #3936 (NIP-39 kind-10011 source + verification cache).
    // Column order/types must match Drift's
    // m.createAll() output (pinned by the schema-parity tests in
    // app_database_test.dart).
    final identityEventsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='identity_events'",
    ).get();

    if (identityEventsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE identity_events (
          pubkey TEXT NOT NULL PRIMARY KEY,
          tags_json TEXT NOT NULL,
          source_kind INTEGER NOT NULL,
          source_created_at INTEGER NULL,
          source_event_id TEXT NULL
        )
      ''');
    }

    // The staleness stamps arrived in v3 on an already-existing table, so a
    // damaged database can carry identity_events without them. Recreating the
    // table above only covers the missing-table case; these two cover the
    // missing-column case that the v3 upgrade would otherwise be the only
    // path to.
    await _addColumnIfMissing(
      'identity_events',
      'source_created_at',
      'INTEGER NULL',
    );
    await _addColumnIfMissing(
      'identity_events',
      'source_event_id',
      'TEXT NULL',
    );

    // Check if identity_verifications table exists, create if missing.
    // Added for #3936 — same pattern as identity_events above. No index:
    // the only access is a primary-key lookup on pubkey.
    final identityVerificationsResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='identity_verifications'",
    ).get();

    if (identityVerificationsResult.isEmpty) {
      await customStatement('''
        CREATE TABLE identity_verifications (
          pubkey TEXT NOT NULL PRIMARY KEY,
          verified_claims_json TEXT NOT NULL,
          checked_at_floor INTEGER NOT NULL
        )
      ''');
    }

    // Check if vanished_profiles table exists, create if missing.
    // Column order/types must match Drift's
    // m.createAll() output (pinned by the schema-parity tests in
    // app_database_test.dart). No index: the only access is a primary-key
    // lookup on pubkey.
    final vanishedProfilesResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='vanished_profiles'",
    ).get();

    if (vanishedProfilesResult.isEmpty) {
      await customStatement('''
        CREATE TABLE vanished_profiles (
          pubkey TEXT NOT NULL PRIMARY KEY,
          detected_at INTEGER NOT NULL
        )
      ''');
    }

    // Check if seen_videos table exists, create if missing.
    // Added for client-seen filtering (unbounded id+lastSeen, ~1yr TTL).
    // Schema version stays at 1 — same runtime CREATE-IF-NOT-EXISTS pattern
    // as vanished_profiles above. Column order/types must match Drift's
    // m.createAll() output. Single index on last_seen_at for TTL pruning.
    final seenVideosResult = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name='seen_videos'",
    ).get();

    if (seenVideosResult.isEmpty) {
      await customStatement('''
        CREATE TABLE seen_videos (
          video_id TEXT NOT NULL,
          first_seen_at INTEGER NOT NULL,
          last_seen_at INTEGER NOT NULL,
          PRIMARY KEY (video_id)
        )
      ''');
    }
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_seen_videos_last_seen_at
      ON seen_videos (last_seen_at DESC)
    ''');

    // Denormalized NIP-33 d-tag column so replaceable-event upserts can use
    // an indexed lookup instead of decoding the tags JSON of every
    // (pubkey, kind) row (on-device profiling: ~23% of main-isolate CPU).
    await _addColumnIfMissing('event', 'd_tag', 'TEXT');

    // Durable group-send batch identity (PR #6046). Nullable TEXT on both DM
    // tables. Fresh installs get it from Drift's createAll(); this ALTER only
    // fires for DBs created before the column existed. See tables.dart for the
    // semantics.
    await _addColumnIfMissing('outgoing_dms', 'send_batch_id', 'TEXT');
    await _addColumnIfMissing('direct_messages', 'send_batch_id', 'TEXT');

    // The environment a queued DM belongs to (#10148), for DBs created before
    // v22; see tables.dart.
    await _addColumnIfMissing('outgoing_dms', 'environment', 'TEXT NULL');

    // The unconfirmed recipient wrap a queued DM re-sends (#8441), for DBs
    // created before v34; see tables.dart.
    await _addColumnIfMissing(
      'outgoing_dms',
      'unconfirmed_recipient_wrap_json',
      'TEXT NULL',
    );

    // Addressable coordinate for own-like state, so it survives a target
    // edit that mints a new event id for the same coordinate (#6020).
    await _addColumnIfMissing('personal_reactions', 'addressable_id', 'TEXT');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_personal_reactions_addressable_id
      ON personal_reactions (addressable_id)
    ''');

    // Stable video route for cached notification placeholders. Video-sourced
    // mention rows and edited NIP-33 videos should not jump row type or route
    // through stale event ids while waiting for the first REST refresh.
    await _addColumnIfMissing('notifications', 'video_addressable_id', 'TEXT');
    await _addColumnIfMissing(
      'notifications',
      'has_comment_target',
      'INTEGER NOT NULL DEFAULT 0',
    );

    // Create the event indexes unconditionally. The `List<Index> get
    // indexes` getter on NostrEvents is not wired through
    // `@DriftDatabase(...)`, so Drift's m.createAll() never creates them —
    // this runtime path is the source of truth for the index set (same
    // pattern as outgoing_dms above; keep in sync with tables.dart).
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_event_kind_created_at$eventIndexSuffix
      ON event (kind, created_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_event_pubkey_created_at$eventIndexSuffix
      ON event (pubkey, created_at)
    ''');
    // The trailing created_at makes the replaceable-upsert MAX(created_at)
    // lookup a covering-index seek; without it SQLite's min/max
    // optimization picks idx_event_kind_created_at and reverse-scans the
    // kind partition (PR #5957 review). The DROP cleans up the narrower
    // predecessor index from pre-release builds of this change.
    final predecessor = await customSelect(
      "SELECT 1 FROM sqlite_master WHERE type='index' AND tbl_name='event' "
      "AND name='idx_event_pubkey_kind_d_tag'",
    ).get();
    if (predecessor.isNotEmpty) {
      await customStatement('DROP INDEX idx_event_pubkey_kind_d_tag');
    }
    await customStatement('''
      CREATE INDEX IF NOT EXISTS
      idx_event_pubkey_kind_d_tag_created_at$eventIndexSuffix
      ON event (pubkey, kind, d_tag, created_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_event_created_at$eventIndexSuffix
      ON event (created_at)
    ''');
    await customStatement('''
      CREATE INDEX IF NOT EXISTS idx_event_expire_at$eventIndexSuffix
      ON event (expire_at)
    ''');

    // Populate new columns from existing JSON data blobs
    await _backfillFilePathColumns();
    await _backfillEventDTagColumn();
  }

  /// Checks damage against the version already on disk. Tables and columns
  /// introduced by the pending upgrade are expected to be absent.
  Future<bool> _needsSchemaRepair({
    required int expectedVersion,
    required bool useV36CacheIndexes,
  }) async {
    for (final table in legacyV1NormalizationRepairTables) {
      if (!await _tableExists(table)) {
        return true;
      }
    }
    if (expectedVersion >= 42 &&
        (!await _tableExists('dm_push_tickets') ||
            !await _tableExists('dm_push_ticket_revocations') ||
            !await _tableExists('dm_push_ticket_handoffs') ||
            !await _tableExists('dm_notify_requests'))) {
      return true;
    }

    final requiredColumns = <String, List<String>>{
      'event': ['d_tag', if (expectedVersion >= 33) 'signature_verified'],
      'clips': [
        'file_path',
        'thumbnail_path',
        'owner_pubkey',
        'deleted_at',
        'category_id',
        'archived_at',
      ],
      'drafts': [
        'rendered_file_path',
        'rendered_thumbnail_path',
        'custom_thumbnail_path',
        'owner_pubkey',
      ],
      'notifications': [
        'owner_pubkey',
        'video_addressable_id',
        'has_comment_target',
      ],
      'direct_messages': [
        if (expectedVersion >= 37) 'recipient_accepted_environment',
        'message_kind',
        'file_type',
        'encryption_algorithm',
        'decryption_key',
        'decryption_nonce',
        'file_hash',
        'original_file_hash',
        'file_size',
        'dimensions',
        'blurhash',
        'thumbnail_url',
        'tags_json',
        'owner_pubkey',
        'is_deleted',
        'send_batch_id',
      ],
      'conversations': [
        'current_user_has_sent',
        'owner_pubkey',
        'dm_protocol',
        'last_read_timestamp',
        'is_dismissed',
        'last_message_created_at',
        if (expectedVersion >= 40) 'last_message_id',
        'retained_message_ids',
      ],
      'pending_product_events': ['owner_pubkey'],
      'dm_message_reactions': ['recipient_pubkeys'],
      'outgoing_dms': [
        'send_batch_id',
        'environment',
        if (expectedVersion >= 34) 'unconfirmed_recipient_wrap_json',
        if (expectedVersion >= 37) 'skip_nip04_fallback',
        if (expectedVersion >= 38) 'is_video_share',
        if (expectedVersion >= 44) 'unconfirmed_self_wrap_json',
      ],
      'processed_gift_wraps': [
        if (expectedVersion >= 39) 'verified_message_id',
      ],
      'removed_conversations': ['rejoined_at'],
      'personal_reactions': ['addressable_id'],
      'profile_statistics': ['follower_counts_updated_at'],
      'identity_events': ['source_created_at', 'source_event_id'],
      'pending_view_events': [
        'video_addressable_d_tag',
        'video_event_kind',
        'phase',
        'app_version',
        if (expectedVersion >= 41) 'credited_loops',
      ],
      'pending_reports': [
        'moderation_payload',
        'moderation_status',
        'moderation_attempts',
        'report_id',
        'relay_status',
        'zendesk_status',
      ],
    };

    for (final entry in requiredColumns.entries) {
      final columns = await _columnNames(entry.key);
      if (entry.value.any((column) => !columns.contains(column))) {
        return true;
      }
    }

    for (final index in legacyV1NormalizationRepairIndexes) {
      final expected = useV36CacheIndexes
          ? index
          : index.replaceFirst(RegExp(r'_v36$'), '');
      if (!await _indexExists(expected)) {
        return true;
      }
    }

    return false;
  }

  Future<bool> _tableExists(String table) async {
    final rows = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='table' AND name = ?",
      variables: [Variable.withString(table)],
    ).get();
    return rows.isNotEmpty;
  }

  Future<bool> _indexExists(String index) async {
    final rows = await customSelect(
      "SELECT name FROM sqlite_master WHERE type='index' AND name = ?",
      variables: [Variable.withString(index)],
    ).get();
    return rows.isNotEmpty;
  }

  /// Why the v42 push-ticket backfill did not run on this open, or `null`
  /// when it ran or was not due: `missing-input` when a table or column it
  /// reads is absent, otherwise the type name of what it threw. Never a
  /// message: a database error quotes ticket values. For the app to log.
  String? get pushTicketBackfillIssue => _pushTicketBackfillIssue;
  String? _pushTicketBackfillIssue;

  /// Runs the push-ticket backfill without letting it abort the upgrade.
  ///
  /// The tickets it copies also come back with the DM history, so a database
  /// too damaged to read them from opens without them rather than not at all.
  Future<void> _backfillPushTicketsBestEffort() async {
    try {
      final messages = await _columnNames('direct_messages');
      final conversations = await _columnNames('conversations');
      const messageColumns = {
        'owner_pubkey',
        'sender_pubkey',
        'conversation_id',
        'message_kind',
        'tags_json',
        'created_at',
      };
      const conversationColumns = {
        'id',
        'owner_pubkey',
        'participant_pubkeys',
        'is_group',
      };
      if (!messages.containsAll(messageColumns) ||
          !conversations.containsAll(conversationColumns)) {
        _pushTicketBackfillIssue = 'missing-input';
        return;
      }
      await dmPushTicketsDao.backfillFromDirectMessages();
    } on Object catch (error) {
      _pushTicketBackfillIssue = '${error.runtimeType}';
    }
  }

  Future<Set<String>> _columnNames(String table) async {
    final columns = await customSelect('PRAGMA table_info($table)').get();
    return columns.map((row) => row.read<String>('name')).toSet();
  }

  /// Adds a column to a table if it does not already exist.
  Future<void> _addColumnIfMissing(
    String table,
    String column,
    String type,
  ) async {
    final columns = await customSelect('PRAGMA table_info($table)').get();
    final exists = columns.any((row) => row.read<String>('name') == column);
    if (!exists) {
      await customStatement('ALTER TABLE $table ADD COLUMN $column $type');
    }
  }

  /// Rebuilds old `notifications` tables that were keyed only by `id`.
  Future<void> _ensureNotificationsCompositePrimaryKey() async {
    final columns = await customSelect(
      'PRAGMA table_info(notifications)',
    ).get();
    if (columns.isEmpty) return;

    int? ownerPk;
    for (final row in columns) {
      if (row.read<String>('name') == 'owner_pubkey') {
        ownerPk = row.read<int>('pk');
        break;
      }
    }
    if (ownerPk != null && ownerPk > 0) return;

    await customStatement('DROP INDEX IF EXISTS idx_notification_timestamp');
    await customStatement('DROP INDEX IF EXISTS idx_notification_is_read');
    await customStatement(
      'DROP INDEX IF EXISTS idx_notification_owner_timestamp',
    );
    await customStatement(
      'ALTER TABLE notifications RENAME TO notifications_old_pk',
    );
    await customStatement('''
      CREATE TABLE notifications (
        id TEXT NOT NULL,
        type TEXT NOT NULL,
        from_pubkey TEXT NOT NULL,
        target_event_id TEXT NULL,
        target_pubkey TEXT NULL,
        content TEXT NULL,
        timestamp INTEGER NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0 CHECK (is_read IN (0, 1)),
        cached_at INTEGER NOT NULL,
        owner_pubkey TEXT NULL,
        PRIMARY KEY (id, owner_pubkey)
      )
    ''');
    await customStatement('''
      INSERT OR IGNORE INTO notifications (
        id,
        type,
        from_pubkey,
        target_event_id,
        target_pubkey,
        content,
        timestamp,
        is_read,
        cached_at,
        owner_pubkey
      )
      SELECT
        id,
        type,
        from_pubkey,
        target_event_id,
        target_pubkey,
        content,
        timestamp,
        is_read,
        cached_at,
        owner_pubkey
      FROM notifications_old_pk
    ''');
    await customStatement('DROP TABLE notifications_old_pk');
  }

  /// Populates file_path / thumbnail_path columns from JSON data blobs
  /// for rows where they are still NULL.
  Future<void> _backfillFilePathColumns() async {
    // Clips: backfill file_path where missing
    await customStatement(r'''
      UPDATE clips
      SET file_path = json_extract(data, '$.filePath')
      WHERE file_path IS NULL
    ''');

    // Clips: backfill thumbnail_path where missing
    await customStatement(r'''
      UPDATE clips
      SET thumbnail_path = json_extract(data, '$.thumbnailPath')
      WHERE thumbnail_path IS NULL
    ''');

    // Drafts: backfill rendered_file_path where missing
    await customStatement(r'''
      UPDATE drafts
      SET rendered_file_path = json_extract(
            data, '$.finalRenderedClip.filePath'
          )
      WHERE rendered_file_path IS NULL
    ''');

    // Drafts: backfill rendered_thumbnail_path where missing
    await customStatement(r'''
      UPDATE drafts
      SET rendered_thumbnail_path = json_extract(
            data, '$.finalRenderedClip.thumbnailPath'
          )
      WHERE rendered_thumbnail_path IS NULL
    ''');

    // Drafts: backfill custom_thumbnail_path where missing
    await customStatement(r'''
      UPDATE drafts
      SET custom_thumbnail_path = json_extract(data, '$.customThumbnailPath')
      WHERE custom_thumbnail_path IS NULL
    ''');
  }

  /// Populates the denormalized d_tag column for parameterized replaceable
  /// events (kind 30000-39999) that were written before the column existed.
  ///
  /// Matches NostrEventsDao's d-tag semantics: the value of the first 'd'
  /// tag, '' when the tag has no value or the event has no d-tag (NIP-01).
  /// Idempotent — once a row has a non-NULL d_tag it is skipped.
  Future<void> _backfillEventDTagColumn() async {
    await customStatement(r'''
      UPDATE event
      SET d_tag = COALESCE(
        (
          SELECT COALESCE(json_extract(tag.value, '$[1]'), '')
          FROM json_each(event.tags) AS tag
          WHERE json_extract(tag.value, '$[0]') = 'd'
          ORDER BY tag.key
          LIMIT 1
        ),
        ''
      )
      WHERE d_tag IS NULL AND kind >= 30000 AND kind < 40000
    ''');
  }

  // The app shares this connection across account containers. Claim each
  // sweep before its first await so a new scheduler never repeats an in-flight
  // or failed operation. A new database open gives it another attempt.
  bool _metricsSweepPending = true;
  bool _profileEvictionPending = true;

  /// Whether this connection still needs its idle metrics sweep.
  bool get metricsSweepPending => _metricsSweepPending;

  /// Removes metrics stranded by event expiry or replacement, once per open.
  Future<void> sweepOrphanedMetricsOnce() async {
    if (!_metricsSweepPending) return;
    _metricsSweepPending = false;
    await videoMetricsDao.deleteOrphaned();
  }

  /// Whether this connection still needs its idle profile eviction.
  bool get profileEvictionPending => _profileEvictionPending;

  /// Trims the profile cache to its row cap, once per open.
  Future<void> evictOldProfilesOnce() async {
    if (!_profileEvictionPending) return;
    _profileEvictionPending = false;
    await userProfilesDao.enforceRowCap();
  }

  /// Runs cleanup of expired data from all tables.
  ///
  /// This method should be called during app startup to remove:
  /// - Expired Nostr events (based on expire_at timestamp, including NULL)
  /// - Profile stats older than the 30-day `profileStatsRetention` window
  /// - Notification cache rows written more than 7 days ago
  /// - `video_metrics` rows orphaned by an `event` deletion above
  /// - `user_profiles` rows beyond the row cap, oldest by `last_fetched`
  ///
  /// Opening the database sets [includeCacheMaintenance] to false. The app
  /// schedules [sweepOrphanedMetricsOnce] and [evictOldProfilesOnce] at idle
  /// instead. Explicit full cleanups still return all deletion counts.
  Future<CleanupResult> runStartupCleanup({
    bool includeCacheMaintenance = true,
  }) async {
    // Delete expired events (also deletes events with NULL expire_at)
    final expiredEventsDeleted = await nostrEventsDao.deleteExpiredEvents(null);

    // Delete profile stats past the 30-day retention window
    final expiredProfileStatsDeleted = await profileStatsDao.deleteExpired();

    // Delete notification cache rows written more than 7 days ago. Retention
    // is keyed on when the row was cached, not the notification's own age, so
    // still-current notifications about older events survive to hydrate the
    // next cold start.
    final notificationCutoff = DateTime.now().subtract(
      const Duration(days: _notificationRetentionDays),
    );
    final oldNotificationsDeleted = await notificationsDao.deleteCachedBefore(
      notificationCutoff,
    );

    // Sweep video_metrics rows the event deletion above (or a superseded
    // replaceable-event version) just stranded — see
    // VideoMetricsDao.deleteOrphaned for why this can't rely on the
    // declared FK's cascade.
    final orphanedVideoMetricsDeleted = includeCacheMaintenance
        ? await videoMetricsDao.deleteOrphaned()
        : 0;

    // Enforce the user_profiles row cap, oldest by last_fetched first.
    final evictedUserProfilesDeleted = includeCacheMaintenance
        ? await userProfilesDao.enforceRowCap()
        : 0;

    // DM alert requests past the relay's proof lifetime can never be sent.
    // A migration test can open the database at a version before the table.
    if (await _tableExists('dm_notify_requests')) {
      await dmNotifyRequestsDao.deleteExpired(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
      );
    }

    // Profile visits a year old say nothing useful about what is new. Guarded
    // for the same reason as the table above.
    if (await _tableExists('profile_visits')) {
      await profileVisitsDao.deleteExpired(DateTime.now());
    }

    return CleanupResult(
      expiredEventsDeleted: expiredEventsDeleted,
      expiredProfileStatsDeleted: expiredProfileStatsDeleted,
      oldNotificationsDeleted: oldNotificationsDeleted,
      orphanedVideoMetricsDeleted: orphanedVideoMetricsDeleted,
      evictedUserProfilesDeleted: evictedUserProfilesDeleted,
    );
  }
}
