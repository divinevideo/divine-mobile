// ABOUTME: Drift table definitions for OpenVine's shared Nostr database.
// ABOUTME: Defines tables for events, profiles, metrics, stats,
// ABOUTME: notifications, and uploads.

import 'package:drift/drift.dart';

/// Nostr events table storing all cached events from relays.
///
/// Contains all Nostr events including video events (kind 34236), profiles
/// (kind 0), reactions (kind 7), etc.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_event_verified_created_at_v36 '
  'ON event (created_at DESC) WHERE signature_verified = 1',
)
@DataClassName('NostrEventRow')
class NostrEvents extends Table {
  @override
  String get tableName => 'event';

  TextColumn get id => text()();
  TextColumn get pubkey => text()();
  IntColumn get createdAt => integer().named('created_at')();
  IntColumn get kind => integer()();
  TextColumn get tags => text()(); // JSON-encoded array
  TextColumn get content => text()();
  TextColumn get sig => text()();
  TextColumn get sources => text().nullable()(); // JSON-encoded array

  /// Unix timestamp when this cached event should be considered expired.
  /// Null means the event never expires. Used for cache eviction.
  IntColumn get expireAt => integer().nullable().named('expire_at')();

  /// Denormalized NIP-33 d-tag value for parameterized replaceable events
  /// (kind 30000-39999). Empty string when the event has no d-tag (per
  /// NIP-01); NULL for non-parameterized-replaceable kinds. Lets upserts
  /// find the existing version with an indexed lookup instead of decoding
  /// the tags JSON of every (pubkey, kind) row.
  TextColumn get dTag => text().nullable().named('d_tag')();

  /// Whether the exact signature in this row was verified on the client.
  BoolColumn get signatureVerified => boolean()
      .named('signature_verified')
      .withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};

  /// Documents the index set for the event table.
  ///
  /// This getter is not wired through `@DriftDatabase(...)`, so Drift's
  /// `m.createAll()` never creates these indexes. AppDatabase's v1
  /// normalization SQL creates them for fresh, migrated, and repaired
  /// databases; keep both in sync.
  List<Index> get indexes => [
    // Feed queries (WHERE kind = ? ORDER BY created_at DESC); the kind
    // prefix also serves kind-only filters.
    Index(
      'idx_event_kind_created_at_v36',
      'CREATE INDEX IF NOT EXISTS idx_event_kind_created_at_v36 '
          'ON event (kind, created_at)',
    ),

    // Author timeline (WHERE pubkey = ? ORDER BY created_at DESC); the
    // pubkey prefix also serves author-only filters.
    Index(
      'idx_event_pubkey_created_at_v36',
      'CREATE INDEX IF NOT EXISTS idx_event_pubkey_created_at_v36 '
          'ON event (pubkey, created_at)',
    ),

    // Replaceable-event upserts (WHERE pubkey = ? AND kind = ? AND
    // d_tag = ?); the (pubkey, kind) prefix serves standard replaceable
    // upserts and profile queries. The trailing created_at makes the
    // upsert's MAX(created_at) lookup a covering-index seek — without it
    // SQLite's min/max optimization prefers idx_event_kind_created_at_v36
    // (kind-only equality + residual filters), a reverse scan of the
    // whole kind partition (PR #5957 review).
    Index(
      'idx_event_pubkey_kind_d_tag_created_at_v36',
      'CREATE INDEX IF NOT EXISTS idx_event_pubkey_kind_d_tag_created_at_v36 '
          'ON event (pubkey, kind, d_tag, created_at)',
    ),

    // Global recency for queries that also include unchecked events. The
    // verified-signature seed uses the partial index declared above.
    Index(
      'idx_event_created_at_v36',
      'CREATE INDEX IF NOT EXISTS idx_event_created_at_v36 '
          'ON event (created_at)',
    ),

    // Cache eviction (WHERE expire_at IS NULL OR expire_at < ?)
    Index(
      'idx_event_expire_at_v36',
      'CREATE INDEX IF NOT EXISTS idx_event_expire_at_v36 ON event (expire_at)',
    ),
  ];
}

/// Denormalized cache of user profiles extracted from kind 0 events
///
/// Profiles are parsed from kind 0 events and stored here for fast reactive
/// queries.
/// This avoids having to parse JSON for every profile display.
///
/// Retention: row-capped, oldest by `last_fetched` evicted first
/// (`UserProfilesDao.enforceRowCap`, run from
/// `AppDatabase.runStartupCleanup` before the first read).
/// `last_fetched` is a last-*write* stamp,
/// not last-*read*, but a profile that stays relevant keeps getting
/// refetched, which keeps it out of the eviction set. `IdentityEvents` and
/// `IdentityVerifications` are keyed by the same pubkey but are
/// deliberately **not** tied to this table's eviction — see their own
/// class docs for why.
@DataClassName('UserProfileRow')
class UserProfiles extends Table {
  @override
  String get tableName => 'user_profiles';

  TextColumn get pubkey => text()();
  TextColumn get displayName => text().nullable().named('display_name')();
  TextColumn get name => text().nullable()();
  TextColumn get about => text().nullable()();
  TextColumn get picture => text().nullable()();
  TextColumn get banner => text().nullable()();
  TextColumn get website => text().nullable()();
  TextColumn get nip05 => text().nullable()();
  TextColumn get lud16 => text().nullable()();
  TextColumn get lud06 => text().nullable()();
  TextColumn get rawData =>
      text().nullable().named('raw_data')(); // JSON-encoded map
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  TextColumn get eventId => text().named('event_id')();
  DateTimeColumn get lastFetched => dateTime().named('last_fetched')();

  @override
  Set<Column> get primaryKey => {pubkey};
}

/// Denormalized cache of video engagement metrics extracted from video
/// event tags.
///
/// Metrics are parsed from video events (kind 34236, etc.) and stored here
/// for fast sorted queries. This avoids having to parse JSON tags for every
/// sort/filter operation.
///
/// Retention: orphan-swept against `event` (`VideoMetricsDao.deleteOrphaned`,
/// run once per open through `AppDatabase.sweepOrphanedMetricsOnce`, which
/// the app schedules at foreground idle), not the declared
/// `customConstraints` cascade below — `PRAGMA foreign_keys` is never
/// enabled on this connection (see `DraftsDao.deleteDraft`), so that cascade
/// never fires on its own. Once orphans are swept, this table is bounded by
/// whatever bounds `event` (its own TTL sweep), with no separate cap needed.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_metrics_loop_count_v36 '
  'ON video_metrics (loop_count)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_metrics_likes_v36 ON video_metrics (likes)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_metrics_views_v36 ON video_metrics (views)',
)
@DataClassName('VideoMetricRow')
class VideoMetrics extends Table {
  @override
  String get tableName => 'video_metrics';

  TextColumn get eventId => text().named('event_id')();
  IntColumn get loopCount => integer().nullable().named('loop_count')();
  IntColumn get likes => integer().nullable()();
  IntColumn get views => integer().nullable()();
  IntColumn get comments => integer().nullable()();
  RealColumn get avgCompletion => real().nullable().named('avg_completion')();
  IntColumn get hasProofmode => integer().nullable().named('has_proofmode')();
  IntColumn get hasDeviceAttestation =>
      integer().nullable().named('has_device_attestation')();
  IntColumn get hasPgpSignature =>
      integer().nullable().named('has_pgp_signature')();
  DateTimeColumn get updatedAt => dateTime().named('updated_at')();

  @override
  Set<Column> get primaryKey => {eventId};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (event_id) REFERENCES event(id) ON DELETE CASCADE',
  ];
}

/// Cache of profile statistics (followers, following, video counts, etc.)
///
/// Stores aggregated stats for user profiles. Rows are fresh for
/// `profileStatsCacheDuration`; retained 30 days (`profileStatsRetention`),
/// swept by `ProfileStatsDao.deleteExpired` from
/// `AppDatabase.runStartupCleanup`.
@DataClassName('ProfileStatRow')
class ProfileStats extends Table {
  @override
  String get tableName => 'profile_statistics';

  TextColumn get pubkey => text()();
  IntColumn get videoCount => integer().nullable().named('video_count')();
  IntColumn get followerCount => integer().nullable().named('follower_count')();
  IntColumn get followingCount =>
      integer().nullable().named('following_count')();
  IntColumn get totalViews => integer().nullable().named('total_views')();
  IntColumn get totalLikes => integer().nullable().named('total_likes')();
  DateTimeColumn get cachedAt => dateTime().named('cached_at')();
  DateTimeColumn get followerCountsUpdatedAt =>
      dateTime().nullable().named('follower_counts_updated_at')();

  @override
  Set<Column> get primaryKey => {pubkey};
}

/// Persistent storage for notifications
///
/// Stores notification metadata for offline access.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_notification_timestamp '
  'ON notifications (timestamp DESC)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_notification_is_read '
  'ON notifications (is_read)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_notification_owner_timestamp '
  'ON notifications (owner_pubkey, timestamp DESC)',
)
@DataClassName('NotificationRow')
class Notifications extends Table {
  @override
  String get tableName => 'notifications';

  TextColumn get id => text()();
  TextColumn get type => text()(); // like, repost, follow, comment, mention
  TextColumn get fromPubkey => text().named('from_pubkey')();
  TextColumn get targetEventId => text().nullable().named('target_event_id')();
  TextColumn get videoAddressableId =>
      text().nullable().named('video_addressable_id')();
  BoolColumn get hasCommentTarget => boolean()
      .withDefault(const Constant(false))
      .named('has_comment_target')();
  TextColumn get targetPubkey => text().nullable().named('target_pubkey')();
  TextColumn get content => text().nullable()();
  IntColumn get timestamp => integer()(); // Unix timestamp
  BoolColumn get isRead => boolean().withDefault(const Constant(false))();
  DateTimeColumn get cachedAt => dateTime().named('cached_at')();

  /// Hex public key of the account this notification was delivered to.
  /// NULL for legacy rows created before multi-account support; those are
  /// claimed by the next signed-in account via `claimLegacyRows`.
  ///
  /// Notifications are viewer-scoped — the same relay event produces a row
  /// only for the account it targets — so reads must filter on this column
  /// or one account sees another's inbox.
  TextColumn get ownerPubkey => text().nullable().named('owner_pubkey')();

  @override
  Set<Column> get primaryKey => {id, ownerPubkey};
}

/// Tracks video uploads in progress
///
/// Stores pending upload state for resumption after app restart.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_pending_upload_status '
  'ON pending_uploads (status)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_pending_upload_created '
  'ON pending_uploads (created_at DESC)',
)
@DataClassName('PendingUploadRow')
class PendingUploads extends Table {
  @override
  String get tableName => 'pending_uploads';

  TextColumn get id => text()();
  TextColumn get localVideoPath => text().named('local_video_path')();
  TextColumn get nostrPubkey => text().named('nostr_pubkey')();
  TextColumn get status => text()(); // pending, uploading, processing, etc.
  DateTimeColumn get createdAt => dateTime().named('created_at')();
  TextColumn get cloudinaryPublicId =>
      text().nullable().named('cloudinary_public_id')();
  TextColumn get videoId => text().nullable().named('video_id')();
  TextColumn get cdnUrl => text().nullable().named('cdn_url')();
  TextColumn get errorMessage => text().nullable().named('error_message')();
  RealColumn get uploadProgress =>
      real().nullable().named('upload_progress')(); // 0.0 to 1.0
  TextColumn get thumbnailPath => text().nullable().named('thumbnail_path')();
  TextColumn get title => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get hashtags =>
      text().nullable()(); // JSON-encoded array of strings
  TextColumn get nostrEventId => text().nullable().named('nostr_event_id')();
  DateTimeColumn get completedAt =>
      dateTime().nullable().named('completed_at')();
  IntColumn get retryCount =>
      integer().withDefault(const Constant(0)).named('retry_count')();
  IntColumn get videoWidth => integer().nullable().named('video_width')();
  IntColumn get videoHeight => integer().nullable().named('video_height')();
  IntColumn get videoDurationMillis =>
      integer().nullable().named('video_duration_millis')();
  TextColumn get proofManifestJson =>
      text().nullable().named('proof_manifest_json')();
  TextColumn get streamingMp4Url =>
      text().nullable().named('streaming_mp4_url')();
  TextColumn get streamingHlsUrl =>
      text().nullable().named('streaming_hls_url')();
  TextColumn get fallbackUrl => text().nullable().named('fallback_url')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Stores the current user's own reaction events (Kind 7 likes).
///
/// This table tracks the mapping between target events (videos) and the
/// user's reaction event IDs. This mapping is essential for unlikes, which
/// require the reaction event ID to create a Kind 5 deletion event.
///
/// Only stores reactions created by the current user, not reactions from
/// others.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_personal_reactions_user '
  'ON personal_reactions (user_pubkey)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_personal_reactions_reaction_id '
  'ON personal_reactions (reaction_event_id)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_personal_reactions_addressable_id '
  'ON personal_reactions (addressable_id)',
)
@DataClassName('PersonalReactionRow')
class PersonalReactions extends Table {
  @override
  String get tableName => 'personal_reactions';

  /// The event ID that was liked (e.g., video event ID)
  TextColumn get targetEventId => text().named('target_event_id')();

  /// The Kind 7 reaction event ID created by the user
  TextColumn get reactionEventId => text().named('reaction_event_id')();

  /// The pubkey of the user who created this reaction
  TextColumn get userPubkey => text().named('user_pubkey')();

  /// Unix timestamp when the reaction was created
  IntColumn get createdAt => integer().named('created_at')();

  /// Addressable coordinate (`kind:pubkey:d-tag`) of the target event, when
  /// the target is a Kind 30000+ addressable event (e.g. a video).
  ///
  /// Null for likes on non-addressable targets (e.g. comments), which have
  /// no `d` tag / coordinate. Lets own-like state survive a target edit
  /// that mints a new [targetEventId] for the same coordinate (#6020).
  TextColumn get addressableId => text().nullable().named('addressable_id')();

  @override
  Set<Column> get primaryKey => {targetEventId, userPubkey};
}

/// Stores pending offline actions (likes, reposts, follows) for sync on
/// reconnect.
///
/// When the user performs a social action while offline, it's queued here
/// and synced when connectivity is restored.
@DataClassName('PendingActionRow')
class PendingActions extends Table {
  @override
  String get tableName => 'pending_actions';

  /// Unique identifier for this action
  TextColumn get id => text()();

  /// Type of action: like, unlike, repost, unrepost, follow, unfollow
  TextColumn get type => text()();

  /// Target event ID (for likes/reposts) or pubkey (for follows)
  TextColumn get targetId => text().named('target_id')();

  /// Pubkey of the original event author (for likes/reposts)
  TextColumn get authorPubkey => text().nullable().named('author_pubkey')();

  /// Addressable ID for reposts (format: "kind:pubkey:d-tag")
  TextColumn get addressableId => text().nullable().named('addressable_id')();

  /// Kind of the target event (e.g., 34236 for videos)
  IntColumn get targetKind => integer().nullable().named('target_kind')();

  /// Current sync status: pending, syncing, completed, failed
  TextColumn get status => text()();

  /// The pubkey of the user who queued this action
  TextColumn get userPubkey => text().named('user_pubkey')();

  /// When the action was queued
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  /// Number of sync attempts
  IntColumn get retryCount =>
      integer().withDefault(const Constant(0)).named('retry_count')();

  /// Last error message if sync failed
  TextColumn get lastError => text().nullable().named('last_error')();

  /// Timestamp of last sync attempt
  DateTimeColumn get lastAttemptAt =>
      dateTime().nullable().named('last_attempt_at')();

  @override
  Set<Column> get primaryKey => {id};

  List<Index> get indexes => [
    // Index on status for fetching pending actions
    Index(
      'idx_pending_action_status',
      'CREATE INDEX IF NOT EXISTS idx_pending_action_status '
          'ON pending_actions (status)',
    ),
    // Index on user_pubkey for user-specific queries
    Index(
      'idx_pending_action_user',
      'CREATE INDEX IF NOT EXISTS idx_pending_action_user '
          'ON pending_actions (user_pubkey)',
    ),
    // Composite index for user + status
    Index(
      'idx_pending_action_user_status',
      'CREATE INDEX IF NOT EXISTS idx_pending_action_user_status '
          'ON pending_actions (user_pubkey, status)',
    ),
    // Index on created_at for ordering
    Index(
      'idx_pending_action_created',
      'CREATE INDEX IF NOT EXISTS idx_pending_action_created '
          'ON pending_actions (created_at)',
    ),
  ];
}

/// Cache of NIP-05 verification results.
///
/// Stores the verification status of NIP-05 addresses for user profiles.
/// Uses TTL-based expiration:
/// - verified: 24 hours (stable, rarely changes)
/// - failed: 1 hour (allow retry for transient issues)
/// - error: 5 minutes (network issues, retry soon)
@DataClassName('Nip05VerificationRow')
class Nip05Verifications extends Table {
  @override
  String get tableName => 'nip05_verifications';

  /// The pubkey of the user whose NIP-05 is being verified
  TextColumn get pubkey => text()();

  /// The claimed NIP-05 address (e.g., "alice@example.com")
  TextColumn get nip05 => text()();

  /// Verification status: 'verified', 'failed', 'error', 'pending'
  TextColumn get status => text()();

  /// When the verification was performed
  DateTimeColumn get verifiedAt => dateTime().named('verified_at')();

  /// When this cache entry expires (TTL-based)
  DateTimeColumn get expiresAt => dateTime().named('expires_at')();

  @override
  Set<Column> get primaryKey => {pubkey};

  List<Index> get indexes => [
    // Index on expires_at for cache eviction queries
    Index(
      'idx_nip05_expires_at',
      'CREATE INDEX IF NOT EXISTS idx_nip05_expires_at '
          'ON nip05_verifications (expires_at)',
    ),
  ];
}

/// Persistent storage for video drafts
///
/// Stores draft metadata and full serialized JSON for offline access.
/// Key fields are indexed columns for efficient queries; the full draft
/// payload (clips, editor state, etc.) lives in the [data] JSON blob.
@DataClassName('DraftRow')
class Drafts extends Table {
  @override
  String get tableName => 'drafts';

  /// Unique draft identifier (e.g. "draft_1700000000000")
  TextColumn get id => text()();

  /// User-provided title (may be empty)
  TextColumn get title => text().withDefault(const Constant(''))();

  /// User-provided description (may be empty)
  TextColumn get description => text().withDefault(const Constant(''))();

  /// Current publish status: draft, publishing, failed, published
  TextColumn get publishStatus =>
      text().withDefault(const Constant('draft')).named('publish_status')();

  /// Number of publish attempts
  IntColumn get publishAttempts =>
      integer().withDefault(const Constant(0)).named('publish_attempts')();

  /// Last publish error message
  TextColumn get publishError => text().nullable().named('publish_error')();

  /// When the draft was originally created
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  /// When the draft was last modified
  DateTimeColumn get lastModified => dateTime().named('last_modified')();

  /// Full JSON-serialized draft payload (clips, hashtags, editor state, etc.)
  TextColumn get data => text()();

  /// Basename of the final rendered video file (for indexed lookups)
  TextColumn get renderedFilePath =>
      text().nullable().named('rendered_file_path')();

  /// Basename of the final rendered thumbnail (for indexed lookups)
  TextColumn get renderedThumbnailPath =>
      text().nullable().named('rendered_thumbnail_path')();

  /// Basename of the selected custom cover thumbnail (for indexed lookups)
  TextColumn get customThumbnailPath =>
      text().nullable().named('custom_thumbnail_path')();

  /// Hex public key of the account that owns this draft.
  /// NULL for legacy drafts created before multi-account support.
  TextColumn get ownerPubkey => text().nullable().named('owner_pubkey')();

  @override
  Set<Column> get primaryKey => {id};

  List<Index> get indexes => [
    Index(
      'idx_draft_owner_pubkey',
      'CREATE INDEX IF NOT EXISTS idx_draft_owner_pubkey '
          'ON drafts (owner_pubkey)',
    ),
    Index(
      'idx_draft_publish_status',
      'CREATE INDEX IF NOT EXISTS idx_draft_publish_status '
          'ON drafts (publish_status)',
    ),
    Index(
      'idx_draft_last_modified',
      'CREATE INDEX IF NOT EXISTS idx_draft_last_modified '
          'ON drafts (last_modified DESC)',
    ),
    Index(
      'idx_draft_created_at',
      'CREATE INDEX IF NOT EXISTS idx_draft_created_at '
          'ON drafts (created_at DESC)',
    ),
    Index(
      'idx_draft_rendered_file_path',
      'CREATE INDEX IF NOT EXISTS idx_draft_rendered_file_path '
          'ON drafts (rendered_file_path)',
    ),
    Index(
      'idx_draft_rendered_thumbnail_path',
      'CREATE INDEX IF NOT EXISTS idx_draft_rendered_thumbnail_path '
          'ON drafts (rendered_thumbnail_path)',
    ),
    Index(
      'idx_draft_custom_thumbnail_path',
      'CREATE INDEX IF NOT EXISTS idx_draft_custom_thumbnail_path '
          'ON drafts (custom_thumbnail_path)',
    ),
  ];
}

/// Persistent storage for video clips: the clip library and the clips of
/// drafts.
///
/// A library clip normally has a NULL [draftId] and its clip id as row id. A
/// clip inside a draft is keyed `<draftId>:<clipId>`, so one recording can
/// have a library row and draft rows at once. Key fields are indexed columns
/// for efficient queries; the full clip payload (lens metadata, thumbnail
/// info, etc.) lives in the [data] JSON blob.
///
/// Retention: a draft's rows go with it (`DraftsDao.deleteDraft`), because
/// `PRAGMA foreign_keys` is never enabled and the cascade below does not fire.
/// Rows stranded by builds before 1.0.17, which deleted only the draft row,
/// are swept by `ClipsDao.deleteOrphanedDraftClips`, called at startup from
/// `ClipLibraryService.purgeOrphanedDraftClips`. Library rows (`draft_id`
/// NULL) are kept until the user deletes them; trashed rows are purged after
/// the trash retention window.
@DataClassName('ClipRow')
class Clips extends Table {
  @override
  String get tableName => 'clips';

  /// Unique clip identifier
  TextColumn get id => text()();

  /// Foreign key to the parent draft (null for library clips)
  TextColumn get draftId => text().nullable().named('draft_id')();

  /// Position of this clip within the draft (0-based)
  IntColumn get orderIndex =>
      integer().withDefault(const Constant(0)).named('order_index')();

  /// Duration in milliseconds
  IntColumn get durationMs => integer().named('duration_ms')();

  /// When the clip was recorded
  DateTimeColumn get recordedAt => dateTime().named('recorded_at')();

  /// Full JSON-serialized clip payload (file path, thumbnail, lens metadata,
  /// aspect ratio, etc.)
  TextColumn get data => text()();

  /// Basename of the video file (for indexed lookups)
  TextColumn get filePath => text().nullable().named('file_path')();

  /// Basename of the thumbnail file (for indexed lookups)
  TextColumn get thumbnailPath => text().nullable().named('thumbnail_path')();

  /// Hex public key of the account that owns this clip.
  /// NULL for legacy clips created before multi-account support.
  TextColumn get ownerPubkey => text().nullable().named('owner_pubkey')();

  /// Soft-delete marker. NULL = active; non-NULL = in trash since this time.
  /// Trashed clips are filtered out of normal queries and purged after the
  /// retention window. See `ClipLibraryService.purgeExpiredTrash`.
  DateTimeColumn get deletedAt => dateTime().nullable().named('deleted_at')();

  /// Id of the user-created [ClipCategories] row this clip is filed under.
  /// NULL = uncategorized. Cleared when its category is deleted.
  TextColumn get categoryId => text().nullable().named('category_id')();

  /// Archive marker. NULL = active; non-NULL = archived since this time.
  /// Archived clips are hidden from the library's default view and shown
  /// under its Archive filter and any category they remain filed under.
  DateTimeColumn get archivedAt => dateTime().nullable().named('archived_at')();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (draft_id) REFERENCES drafts(id) ON DELETE CASCADE',
  ];

  List<Index> get indexes => [
    Index(
      'idx_clip_owner_pubkey',
      'CREATE INDEX IF NOT EXISTS idx_clip_owner_pubkey '
          'ON clips (owner_pubkey)',
    ),
    // Partial index for library clips (clips without a draft)
    Index(
      'idx_clip_library',
      'CREATE INDEX IF NOT EXISTS idx_clip_library '
          'ON clips (draft_id) WHERE draft_id IS NULL',
    ),
    Index(
      'idx_clip_draft_id',
      'CREATE INDEX IF NOT EXISTS idx_clip_draft_id '
          'ON clips (draft_id)',
    ),
    Index(
      'idx_clip_draft_order',
      'CREATE INDEX IF NOT EXISTS idx_clip_draft_order '
          'ON clips (draft_id, order_index)',
    ),
    Index(
      'idx_clip_recorded_at',
      'CREATE INDEX IF NOT EXISTS idx_clip_recorded_at '
          'ON clips (recorded_at DESC)',
    ),
    Index(
      'idx_clip_file_path',
      'CREATE INDEX IF NOT EXISTS idx_clip_file_path '
          'ON clips (file_path)',
    ),
    Index(
      'idx_clip_thumbnail_path',
      'CREATE INDEX IF NOT EXISTS idx_clip_thumbnail_path '
          'ON clips (thumbnail_path)',
    ),
    Index(
      'idx_clip_deleted_at',
      'CREATE INDEX IF NOT EXISTS idx_clip_deleted_at '
          'ON clips (deleted_at)',
    ),
    Index(
      'idx_clip_category_id',
      'CREATE INDEX IF NOT EXISTS idx_clip_category_id '
          'ON clips (category_id)',
    ),
  ];
}

/// User-created categories for filing library clips.
///
/// The library's All, Archive, and Deleted filters are built in, so they have
/// no row here — this table holds only the categories a user adds themselves.
/// A clip references at most one of them via [Clips.categoryId].
@DataClassName('ClipCategoryRow')
class ClipCategories extends Table {
  @override
  String get tableName => 'clip_categories';

  /// Unique category identifier.
  TextColumn get id => text()();

  /// User-entered display name. Not localized — it is the user's own text.
  TextColumn get name => text()();

  /// Position of this category in the library's chip row (0-based).
  IntColumn get orderIndex =>
      integer().withDefault(const Constant(0)).named('order_index')();

  /// When the category was created.
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  /// Hex public key of the account that owns this category.
  /// NULL for categories created before an account was known.
  TextColumn get ownerPubkey => text().nullable().named('owner_pubkey')();

  @override
  Set<Column> get primaryKey => {id};

  List<Index> get indexes => [
    Index(
      'idx_clip_category_owner_pubkey',
      'CREATE INDEX IF NOT EXISTS idx_clip_category_owner_pubkey '
          'ON clip_categories (owner_pubkey)',
    ),
  ];
}

/// Stores decrypted NIP-17 direct messages (kind 14 rumor content).
///
/// After a gift-wrapped event (kind 1059) is received and decrypted through
/// the seal (kind 13) to the rumor (kind 14), the plaintext message is
/// persisted here for offline access and reactive UI queries.
@DataClassName('DirectMessageRow')
class DirectMessages extends Table {
  @override
  String get tableName => 'direct_messages';

  /// The rumor event ID (kind 14/15 id field).
  TextColumn get id => text()();

  /// Deterministic conversation identifier (SHA-256 of sorted participant
  /// pubkeys). Shared by all messages in the same chat room.
  TextColumn get conversationId => text().named('conversation_id')();

  /// Public key of the message sender.
  TextColumn get senderPubkey => text().named('sender_pubkey')();

  /// For kind 14: decrypted plaintext content.
  /// For kind 15: the encrypted file URL.
  TextColumn get content => text()();

  /// Unix timestamp from the rumor event's created_at.
  IntColumn get createdAt => integer().named('created_at')();

  /// Optional parent message ID (from `e` tag) for threaded replies.
  TextColumn get replyToId => text().nullable().named('reply_to_id')();

  /// The gift-wrap event ID (kind 1059) used for deduplication, unique per
  /// [ownerPubkey].
  ///
  /// An inbound wrap is addressed to one recipient, but an outgoing row stores
  /// the *recipient's* wrap id and a kind-4 row stores the event id both ends
  /// share, so with both accounts on one device one id sits on two accounts'
  /// rows (#6645).
  TextColumn get giftWrapId => text().named('gift_wrap_id')();

  /// Optional conversation subject/title (from `subject` tag).
  TextColumn get subject => text().nullable()();

  /// JSON-encoded tags from the decrypted NIP-17 rumor event.
  TextColumn get tagsJson => text().nullable().named('tags_json')();

  /// The inner event kind: 14 (text) or 15 (file). Defaults to 14.
  IntColumn get messageKind =>
      integer().withDefault(const Constant(14)).named('message_kind')();

  // ---- Kind 15 file metadata (null for kind 14) ----

  /// MIME type of the file before encryption (e.g. `image/jpeg`).
  TextColumn get fileType => text().nullable().named('file_type')();

  /// Encryption algorithm (e.g. `aes-gcm`).
  TextColumn get encryptionAlgorithm =>
      text().nullable().named('encryption_algorithm')();

  /// Hex-encoded AES key for file decryption.
  TextColumn get decryptionKey => text().nullable().named('decryption_key')();

  /// Hex-encoded nonce/IV for file decryption.
  TextColumn get decryptionNonce =>
      text().nullable().named('decryption_nonce')();

  /// SHA-256 hex hash of the encrypted file.
  TextColumn get fileHash => text().nullable().named('file_hash')();

  /// SHA-256 hex hash of the original file before encryption.
  TextColumn get originalFileHash =>
      text().nullable().named('original_file_hash')();

  /// Size of the encrypted file in bytes.
  IntColumn get fileSize => integer().nullable().named('file_size')();

  /// Dimensions in `<width>x<height>` format.
  TextColumn get dimensions => text().nullable()();

  /// BlurHash string for image preview.
  TextColumn get blurhash => text().nullable()();

  /// URL of an encrypted thumbnail (same key/nonce).
  TextColumn get thumbnailUrl => text().nullable().named('thumbnail_url')();

  /// Whether this message has been soft-deleted via a NIP-09 kind 5 event.
  ///
  /// Soft-deleting (rather than hard-deleting) preserves the `giftWrapId` so
  /// the dedup check (`hasGiftWrap`) continues to reject the relay
  /// re-delivering the gift-wrapped event on the next poll cycle.
  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();

  /// Whether this row has already absorbed its cross-protocol twin.
  ///
  /// A dual-send puts one message on the wire twice — a NIP-17 rumor and a
  /// NIP-04 event with unrelated ids — so nothing but the
  /// `(sender, content, ~time)` window can collapse them. That window matched
  /// on *existence*, so one stored copy absorbed every later same-text arrival
  /// inside it, and a peer's genuine repeat was lost in the NIP-04-first
  /// ordering — the very symptom #7324 was filed for, surviving in the other
  /// direction (#8211).
  ///
  /// A twin is 1:1: one message on the wire twice yields exactly one
  /// counterpart, so a row may absorb exactly one. This marks the row that
  /// already did. Self-send matching does not use it — any number of echoes
  /// may legitimately match the user's own persisted send.
  BoolColumn get twinCollapsed =>
      boolean().withDefault(const Constant(false)).named('twin_collapsed')();

  /// Hex public key of the account that received/sent this message.
  ///
  /// Part of the primary key. A NIP-17 group send seals ONE rumor for every
  /// recipient, so two local accounts in the same room receive distinct gift
  /// wraps carrying an identical rumor id, and each must be able to hold its
  /// own row (#6645).
  ///
  /// NOT NULL with an empty-string default rather than nullable, because
  /// SQLite compares NULLs as *distinct* inside a unique constraint: a
  /// nullable owner in the key would stop two legacy rows that share a rumor
  /// id from collapsing, silently weakening the dedup this table relies on.
  /// `''` is already this schema's legacy sentinel — `clearForAccountSwitch`
  /// and `clearUnowned` have always treated `NULL` and `''` alike. Rows
  /// written before multi-account support are backfilled to `''` by the v12
  /// migration.
  TextColumn get ownerPubkey =>
      text().withDefault(const Constant('')).named('owner_pubkey')();

  /// Durable, collision-proof identity of one send invocation. Set on the
  /// sender's local message for 1:1 sends and shared by the single local
  /// message representing a group fan-out. A self-wrap received on another
  /// device preserves it; peer-authored and legacy messages leave it NULL. It
  /// gives same-second 1:1 sends distinct rumor ids and lets group recovery and
  /// optimistic UI grouping match a fan-out by an exact value instead of the
  /// collision-prone `(sender, content, created_at ±5s)` tuple.
  TextColumn get sendBatchId => text().nullable().named('send_batch_id')();

  /// Serialized kind-5 rumor for an own delete-for-everyone that is awaiting
  /// confirmed delivery or was blocked. Null for every other row.
  ///
  /// Stored rather than rebuilt so every retry replays a byte-identical rumor
  /// id, keeping one retraction one kind-5 however many attempts it takes.
  /// Receive-side dedup does not collapse the repeats — it is keyed on
  /// gift-wrap id and NIP-59 gives every wrap a fresh ephemeral key — so what
  /// makes them harmless is that re-applying a deletion is a no-op. Mirrors
  /// `DmReactions.rumorEventJson`, which serves the same purpose for a
  /// reaction removal.
  TextColumn get deletionRumorJson =>
      text().nullable().named('deletion_rumor_json')();

  /// Delivery state of the kind-5 in [deletionRumorJson]; null when the row
  /// carries no own deletion. Values: `deletion_pending` (soft-deleted
  /// locally, wrap awaiting a confirmed relay `OK`), `deletion_unconfirmed`
  /// (the automatic retries ran out unconfirmed; retried again by a later
  /// launch or by the sender, #10012), `deletion_sent` (confirmed, terminal),
  /// `deletion_blocked` (send policy blocked every failed recipient,
  /// terminal; other recipients may have succeeded).
  ///
  /// Reaction removals likewise record a distinct `deletion_refused` status
  /// in their publish-status column. A block describes the current attempt,
  /// not whether the original message or reaction was previously delivered.
  /// Both distinct values stop automatic retries without asserting delivery.
  TextColumn get deletionPublishStatus =>
      text().nullable().named('deletion_publish_status')();

  /// The wraps relays hold of the kind-5 in [deletionRumorJson], recorded by
  /// attempts that did not deliver it to every member (#10012): a JSON object
  /// from each recipient's hex pubkey to
  /// `{"wrap": <gift-wrap event id>, "delivered": <bool>}`. NULL when no
  /// attempt recorded one.
  ///
  /// A delivered wrap is that member's copy, so a retry sends them nothing
  /// again. Any other is a wrap a fallback-pool relay accepted while their
  /// kind-10050 inbox could not be read: a retry sends them nothing while
  /// their inbox stays unreadable, counts that wrap as delivered once they
  /// turn out to advertise no inbox, and wraps the retraction again only once
  /// their inbox is found.
  ///
  /// Under the sender's own hex pubkey, never a recipient, the record names
  /// the sender's own copy once one lands (#10016), so a retry publishes no
  /// other.
  ///
  /// Lives as long as the rumor it was recorded for: cleared when the
  /// retraction is confirmed or a different kind-5 replaces it, and kept,
  /// like the rumor, by a blocked one.
  TextColumn get heldDeletionWraps =>
      text().nullable().named('held_deletion_wraps')();

  /// Environment where this installation observed recipient-route acceptance.
  /// History sync never sets this, even for the sender's own gift wrap.
  /// `''` means accepted while no environment was set.
  TextColumn get recipientAcceptedEnvironment => text().nullable()();

  /// Owner-scoped so the same immutable rumor id can be represented once per
  /// local account. NIP-17 seals one rumor per group message and NIP-59 wraps
  /// it separately for each recipient, so on a device holding two accounts in
  /// the same room both wraps decrypt to one id — which a global key could
  /// only store once, dropping the second account's copy (#6645).
  @override
  Set<Column> get primaryKey => {id, ownerPubkey};

  List<Index> get indexes => [
    Index(
      'idx_dm_conversation_id',
      'CREATE INDEX IF NOT EXISTS idx_dm_conversation_id '
          'ON direct_messages (conversation_id)',
    ),
    Index(
      'idx_dm_conversation_created',
      'CREATE INDEX IF NOT EXISTS idx_dm_conversation_created '
          'ON direct_messages (conversation_id, created_at DESC)',
    ),
    Index(
      'idx_dm_gift_wrap_id',
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_dm_gift_wrap_id '
          'ON direct_messages (gift_wrap_id, owner_pubkey)',
    ),
    Index(
      'idx_dm_sender',
      'CREATE INDEX IF NOT EXISTS idx_dm_sender '
          'ON direct_messages (sender_pubkey)',
    ),
    Index(
      'idx_dm_owner_pubkey',
      'CREATE INDEX IF NOT EXISTS idx_dm_owner_pubkey '
          'ON direct_messages (owner_pubkey)',
    ),
    Index(
      'idx_dm_owner_conversation',
      'CREATE INDEX IF NOT EXISTS idx_dm_owner_conversation '
          'ON direct_messages (owner_pubkey, conversation_id, created_at DESC)',
    ),
  ];
}

/// Stores NIP-25 emoji reactions on NIP-17 direct messages.
///
/// Reactions ride the same seal+gift-wrap envelope as kind 14/15 messages
/// (NIP-17 spec line 14: "kind 7 reactions may be sent to an encrypted
/// chat"). Each row stores one reaction by one user on one target message.
///
/// Dedup is `(id, owner_pubkey)` — the reaction rumor id is stable across
/// the recipient + self gift-wraps; on a multi-device account both wraps
/// can arrive locally and must collapse to one row.
@DataClassName('DmReactionRow')
class DmMessageReactions extends Table {
  @override
  String get tableName => 'dm_message_reactions';

  /// The reaction rumor event id (kind 7). Stable across recipient + self
  /// wraps. Combined with [ownerPubkey] it forms the dedup key.
  TextColumn get id => text()();

  /// Conversation the target message belongs to. Indexed for chip render.
  TextColumn get conversationId => text().named('conversation_id')();

  /// Rumor id of the kind-14/15 message being reacted to.
  TextColumn get targetMessageId => text().named('target_message_id')();

  /// Pubkey of the author of the target message. Carried so future detail
  /// sheets and NIP-25 `p` tag echoes don't need a join.
  TextColumn get targetMessageAuthor => text().named('target_message_author')();

  /// Pubkey of the user who created this reaction.
  TextColumn get reactorPubkey => text().named('reactor_pubkey')();

  /// Reaction content. Almost always an emoji codepoint; per NIP-25 may
  /// also be a NIP-30 `:shortcode:` (rendered as-is at v1, no lookup).
  TextColumn get emoji => text()();

  /// Unix timestamp from the rumor's `created_at`.
  IntColumn get createdAt => integer().named('created_at')();

  /// The first gift-wrap id we observed carrying this reaction. Kept for
  /// dedup-of-incoming and for relay-replay protection. Nullable for
  /// optimistic rows that have not yet been published.
  TextColumn get giftWrapId => text().nullable().named('gift_wrap_id')();

  /// Hex public key of the account viewing this reaction (multi-account
  /// isolation).
  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// Soft-delete marker for NIP-09 kind 5 deletions and for own-reaction
  /// supersede (cap-at-one). Soft delete preserves the audit trail and
  /// blocks stale relay re-delivery from "un-deleting" the row.
  BoolColumn get isDeleted =>
      boolean().withDefault(const Constant(false)).named('is_deleted')();

  /// Serialized rumor JSON for pending rows that may need retry.
  /// Null once successfully published.
  TextColumn get rumorEventJson =>
      text().nullable().named('rumor_event_json')();

  /// Publish status for outgoing rows; null for incoming (received from
  /// relay). Values: `pending`, `sent`, `failed`, `blocked` (send-policy
  /// refused, terminal), `deletion_pending` (soft-deleted, kind-5 awaiting
  /// durable delivery), `deletion_sent` (kind-5 confirmed, terminal),
  /// `deletion_refused` (send policy refused the kind-5; automatic retries
  /// stopped, retained for user retry), and `deletion_unconfirmed` (a run of
  /// automatic retries ended without a relay confirming the kind-5; shown for
  /// user retry and retried again by a later launch).
  TextColumn get publishStatus => text().nullable().named('publish_status')();

  /// JSON-encoded list of the pubkeys this reaction, and its kind-5 removal,
  /// are gift-wrapped to: normally every participant of the conversation it
  /// was queued in except the owner. A superseded reaction that had none
  /// records its own conversation's participants plus the replacing
  /// reaction's recipients.
  ///
  /// A retry or a removal replays this set instead of re-reading
  /// `conversations`, whose rows removing the account from the device deletes
  /// while the queued rows here are kept, set included (#7880). A self-wrap
  /// echo that re-files the row under another conversation leaves the set as
  /// it is.
  ///
  /// NULL means the set is not established: a received reaction, a row
  /// queued before schema v20, a row queued while its recipients could not
  /// be established, or a row the group-recovery pass has moved.
  TextColumn get recipientPubkeys =>
      text().nullable().named('recipient_pubkeys')();

  /// The wraps relays hold of this reaction, recorded by attempts that did
  /// not deliver it to every member (#10012): a JSON object from each
  /// recipient's hex pubkey to
  /// `{"wrap": <gift-wrap event id>, "delivered": <bool>}`. NULL when no
  /// attempt recorded one.
  ///
  /// A delivered wrap is that member's copy, so a retry sends them nothing
  /// again. Any other is a wrap a fallback-pool relay accepted while their
  /// kind-10050 inbox could not be read: a retry sends them nothing while
  /// their inbox stays unreadable, counts that wrap as delivered once they
  /// turn out to advertise no inbox, and wraps the reaction again only once
  /// their inbox is found.
  ///
  /// Lives as long as the reaction rumor in [rumorEventJson]: cleared when
  /// the reaction is confirmed or blocked, when its removal replaces the
  /// rumor, and when a re-reaction revives the row.
  TextColumn get heldReactionWraps =>
      text().nullable().named('held_reaction_wraps')();

  /// [heldReactionWraps] for the kind-5 that removes the reaction, a separate
  /// rumor stored on the same row once the reaction is removed. Cleared when
  /// the removal is confirmed, when a different kind-5 replaces it, and when a
  /// re-reaction revives the row; a refused removal keeps it with its rumor.
  TextColumn get heldRemovalWraps =>
      text().nullable().named('held_removal_wraps')();

  @override
  Set<Column> get primaryKey => {id, ownerPubkey};

  List<Index> get indexes => [
    Index(
      'idx_dm_reactions_target_live',
      'CREATE INDEX IF NOT EXISTS idx_dm_reactions_target_live '
          'ON dm_message_reactions '
          '(conversation_id, target_message_id) '
          'WHERE is_deleted = 0',
    ),
    Index(
      'idx_dm_reactions_reactor',
      'CREATE INDEX IF NOT EXISTS idx_dm_reactions_reactor '
          'ON dm_message_reactions '
          '(target_message_id, reactor_pubkey) '
          'WHERE is_deleted = 0',
    ),
    Index(
      'idx_dm_reactions_owner_created',
      'CREATE INDEX IF NOT EXISTS idx_dm_reactions_owner_created '
          'ON dm_message_reactions (owner_pubkey, created_at)',
    ),
    // Cap-at-one storage invariant (#5419): at most one LIVE reaction per
    // (target_message_id, reactor_pubkey, owner_pubkey). Applied by
    // AppDatabase's v1 normalization SQL after a dedup pass; mirrored here for
    // documentation parity. The getter is not wired through
    // @DriftDatabase(indexes:), so the customStatement is the source of truth.
    Index(
      'idx_dm_reactions_unique_live',
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_dm_reactions_unique_live '
          'ON dm_message_reactions '
          '(target_message_id, reactor_pubkey, owner_pubkey) '
          'WHERE is_deleted = 0',
    ),
  ];
}

/// Denormalized conversation metadata for fast list queries.
///
/// Each row represents a unique chat room defined by the set of participant
/// pubkeys. Updated whenever a new message arrives in the conversation.
///
/// Retention: one row per room per account, kept while the account is known
/// on this device. A switch or plain sign-out keeps the departing account's
/// rows, which carry its read state, and deletes its messages; removing the
/// account from the device or deleting it deletes them (the `DM tables` step
/// of `userDataCleanupService` in the app, #10276).
@DataClassName('ConversationRow')
class Conversations extends Table {
  @override
  String get tableName => 'conversations';

  /// Deterministic conversation identifier (SHA-256 of sorted participant
  /// pubkeys).
  TextColumn get id => text()();

  /// JSON-encoded list of participant pubkeys (sorted).
  TextColumn get participantPubkeys => text().named('participant_pubkeys')();

  /// Whether this is a group conversation (more than 2 participants).
  BoolColumn get isGroup =>
      boolean().withDefault(const Constant(false)).named('is_group')();

  /// Preview text of the last message.
  TextColumn get lastMessageContent =>
      text().nullable().named('last_message_content')();

  /// Exact local message behind the preview, when known.
  TextColumn get lastMessageId => text().nullable()();

  /// Unix timestamp of the last message.
  IntColumn get lastMessageTimestamp =>
      integer().nullable().named('last_message_timestamp')();

  /// Pubkey of the last message sender.
  TextColumn get lastMessageSenderPubkey =>
      text().nullable().named('last_message_sender_pubkey')();

  /// Optional conversation title (from `subject` tag).
  TextColumn get subject => text().nullable()();

  /// Whether the conversation has unread messages.
  BoolColumn get isRead =>
      boolean().withDefault(const Constant(true)).named('is_read')();

  /// Cached dismissal projection. [ConversationDismissals] retains the state
  /// when these conversation rows are deleted, as removing the account from
  /// the device does; sign-out and account switching keep them (#10276).
  BoolColumn get isDismissed =>
      boolean().withDefault(const Constant(false)).named('is_dismissed')();

  /// Per-conversation read cursor (unix seconds) for cross-device read-state
  /// sync (#4977). Monotonic high-water mark of the newest message the user
  /// has read; published encrypted-to-self over Nostr and restored on
  /// reinstall. NULL until the conversation is first read. A message from
  /// someone else never advances it. Reading the chat does, on this device or
  /// another, and only ever forward (`max`).
  IntColumn get lastReadTimestamp =>
      integer().nullable().named('last_read_timestamp')();

  /// The rumor's own `created_at` for the message in the preview, before
  /// ingest bounds [lastMessageTimestamp] by the local clock.
  ///
  /// The two differ when the sender's clock runs ahead. A re-download after
  /// the local clock has passed `created_at` stores the larger value, so a
  /// read cursor taken from the bounded one would leave the chat unread
  /// (#10276). NULL when the preview was rebuilt from stored messages.
  IntColumn get lastMessageCreatedAt =>
      integer().nullable().named('last_message_created_at')();

  /// Known message IDs at the kept preview's boundary, captured before an
  /// account switch clears local history. Dismissing the kept row can then
  /// distinguish replay from a genuinely new message in the same second.
  /// Cleared when its timestamp changes; owned and deleted with this row.
  TextColumn get retainedMessageIds =>
      text().nullable().named('retained_message_ids')();

  /// Whether the current user has sent a message in this conversation.
  BoolColumn get currentUserHasSent => boolean()
      .withDefault(const Constant(false))
      .named('current_user_has_sent')();

  /// Unix timestamp when the conversation was first created.
  IntColumn get createdAt => integer().named('created_at')();

  /// Hex public key of the account that owns this conversation view.
  ///
  /// Part of the primary key, for the same reason as
  /// [DirectMessages.ownerPubkey]: the conversation id is derived from the
  /// participant set, which is owner-independent, so two local accounts in one
  /// room compute the same id. With a global key the second account's upsert
  /// did not merely fail — `ownerPubkey` merged as `coalesce(excluded, old)`,
  /// so the incoming owner won and the room disappeared from the first
  /// account's inbox (#6645).
  ///
  /// NOT NULL with an empty-string default; see [DirectMessages.ownerPubkey]
  /// for why a nullable column cannot carry this invariant.
  TextColumn get ownerPubkey =>
      text().withDefault(const Constant('')).named('owner_pubkey')();

  /// The DM protocol used for this conversation: 'nip04' or 'nip17'.
  /// NULL when the protocol is unknown (e.g. conversation created before
  /// protocol tracking was added).
  TextColumn get dmProtocol => text().nullable().named('dm_protocol')();

  /// Owner-scoped for the same reason as [DirectMessages]: the id is a hash of
  /// the participant set and carries no owner, so two local accounts in one
  /// room derive the same value (#6645).
  @override
  Set<Column> get primaryKey => {id, ownerPubkey};

  List<Index> get indexes => [
    Index(
      'idx_conversation_last_message',
      'CREATE INDEX IF NOT EXISTS idx_conversation_last_message '
          'ON conversations (last_message_timestamp DESC)',
    ),
    Index(
      'idx_conversation_is_read',
      'CREATE INDEX IF NOT EXISTS idx_conversation_is_read '
          'ON conversations (is_read)',
    ),
    Index(
      'idx_conversation_owner_pubkey',
      'CREATE INDEX IF NOT EXISTS idx_conversation_owner_pubkey '
          'ON conversations (owner_pubkey)',
    ),
  ];
}

/// Stores the current user's own repost events (Kind 16 generic reposts).
///
/// This table tracks the mapping between addressable video IDs and the
/// user's repost event IDs. This mapping is essential for unreposts, which
/// require the repost event ID to create a Kind 5 deletion event.
///
/// Only stores reposts created by the current user, not reposts from others.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_personal_reposts_user '
  'ON personal_reposts (user_pubkey)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_personal_reposts_repost_id '
  'ON personal_reposts (repost_event_id)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_personal_reposts_user_created '
  'ON personal_reposts (user_pubkey, created_at DESC)',
)
@DataClassName('PersonalRepostRow')
class PersonalReposts extends Table {
  @override
  String get tableName => 'personal_reposts';

  /// The addressable ID of the video that was reposted.
  /// Format: `34236:<author_pubkey>:<d-tag>`
  TextColumn get addressableId => text().named('addressable_id')();

  /// The Kind 16 repost event ID created by the user
  TextColumn get repostEventId => text().named('repost_event_id')();

  /// The pubkey of the original video author
  TextColumn get originalAuthorPubkey =>
      text().named('original_author_pubkey')();

  /// The pubkey of the user who created this repost
  TextColumn get userPubkey => text().named('user_pubkey')();

  /// Unix timestamp when the repost was created
  IntColumn get createdAt => integer().named('created_at')();

  @override
  Set<Column> get primaryKey => {addressableId, userPubkey};
}

/// The signed-in user's own Nostr events, replacing the hand-rolled
/// `personal_events` / `personal_events_metadata` Hive boxes (#6986).
///
/// Deliberately has **no `expire_at` column**. `deleteExpiredEvents` on the
/// shared [NostrEvents] table removes rows whose `expire_at` IS NULL as well
/// as past-dated ones, so a personal event stored there would be destroyed on
/// the next cold start. Keeping this data in its own table means the sweep
/// cannot reach it by construction, rather than by exclusion logic that has to
/// stay correct forever.
///
/// Retention is decided per row by [retention] and applied on write:
///
/// * Replaceable kinds (0, 3, 10000-19999) collapse — writing one deletes the
///   previous `(pubkey, kind)` row, so contact-list history cannot accumulate.
///   Before #6986 every follow/unfollow appended a full 42.5 KiB kind-3 row
///   that was never evicted.
/// * Everything else is durable and trimmed to the newest rows per owner. The
///   load-bearing member is the signed-but-unpublished video event that
///   "Try Again" reuses.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_personal_events_pubkey_kind_created_at '
  'ON personal_events (pubkey, kind, created_at DESC)',
)
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_personal_events_pubkey_created_at '
  'ON personal_events (pubkey, created_at DESC)',
)
@DataClassName('PersonalEventRow')
class PersonalEvents extends Table {
  @override
  String get tableName => 'personal_events';

  /// The Nostr event id (64-char hex).
  TextColumn get id => text()();

  /// Author pubkey (64-char hex). Always the signed-in user; the column
  /// exists so reads are an indexed predicate rather than a post-hoc filter,
  /// and so one device can hold several accounts' rows without their costs
  /// leaking into each other.
  TextColumn get pubkey => text()();

  IntColumn get kind => integer()();

  IntColumn get createdAt => integer().named('created_at')();

  /// JSON-encoded array of tag arrays.
  TextColumn get tags => text()();

  TextColumn get content => text()();

  TextColumn get sig => text()();

  /// Retention policy applied when this row was written. See
  /// `PersonalEventRetention` in the DAO.
  IntColumn get retention => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Durable queue of outgoing NIP-17 direct messages.
///
/// Holds rows for messages that the user has attempted to send but whose
/// publish to relays is not yet fully confirmed. NIP-17 is **two**
/// independent kind-1059 publishes (recipient gift wrap + self gift
/// wrap), tracked separately so a partial-delivery state can be retried
/// without re-publishing the recipient wrap and double-delivering.
///
/// Lifecycle:
/// - Insert with both statuses = `pending` immediately before
///   `NIP17MessageService.sendPrivateMessage`.
/// - On result: update each status to `sent` or `failed` based on the
///   per-wrap publish outcome (`NIP17SendResult.success` for recipient,
///   `NIP17SendResult.selfWrapPublished` for self).
/// - When **both** statuses are `sent`: delete the row in the same
///   transaction that inserts the corresponding `direct_messages` row.
///   Atomicity prevents the watcher from observing a window where the
///   message is in neither table.
/// - When **either** status is `failed`: keep the row, populate
///   `last_error` and `last_attempt_at`, increment `retry_count`.
///   Background retry service replays only the still-failed wrap.
///
/// `rumor_event_json` stores the serialized rumor (kind 14/15 unsigned
/// event) so retries re-wrap the **same** rumor — preserves the
/// rumor's `id` (a hash of its fields) so the receiver's gift-wrap
/// dedup correctly drops the duplicate publish on retry.
@DataClassName('OutgoingDmRow')
class OutgoingDms extends Table {
  @override
  String get tableName => 'outgoing_dms';

  /// Opaque durable queue-row handle. It equals the rumor event id for 1:1
  /// and legacy sends. Group sends append the recipient pubkey because one
  /// shared wire rumor needs separate delivery state for each recipient.
  TextColumn get id => text()();

  /// Deterministic conversation identifier (SHA-256 of sorted
  /// participant pubkeys). Same shape as `direct_messages.conversation_id`
  /// so the BLoC can `Rx.combineLatest2(watchMessages, watchOutgoing)`
  /// for a conversation view.
  TextColumn get conversationId => text().named('conversation_id')();

  /// Recipient's hex pubkey for the 1:1 path. (Group sends file one row
  /// per participant — `conversation_id` is the group conversation, but
  /// each row is targeted at one recipient.)
  TextColumn get recipientPubkey => text().named('recipient_pubkey')();

  /// Plaintext message content. Stored alongside `rumor_event_json` so
  /// the UI can render the bubble without re-parsing the rumor on every
  /// rebuild. Authoritative source for retries is `rumor_event_json`.
  TextColumn get content => text()();

  /// Unix timestamp from the rumor event's `created_at`. Stable across
  /// retries because the rumor itself is reused.
  IntColumn get createdAt => integer().named('created_at')();

  /// Serialized JSON of the unsigned NIP-17 rumor (kind 14 or 15). Used
  /// on retry so we re-wrap the same rumor — preserving `rumor.id`,
  /// which is what the receiver's gift-wrap dedup keys on.
  TextColumn get rumorEventJson => text().named('rumor_event_json')();

  /// The rumor event kind (14 = text, 15 = file). Defaults to 14.
  IntColumn get messageKind =>
      integer().withDefault(const Constant(14)).named('message_kind')();

  /// Optional reply target rumor id.
  TextColumn get replyToId => text().nullable().named('reply_to_id')();

  /// Status of the recipient gift-wrap publish: `pending` | `sent` |
  /// `failed` | `blocked` | `cancelled`. Stored as a string (rather than an
  /// int-coded enum) so a dump of the table is human-readable. Adding a new
  /// state requires a matching update to `OutgoingWrapStatus` in the DAO — the
  /// read path throws on unknown values rather than silently coercing them
  /// back to `pending` (which would put corrupt or future-schema rows
  /// back into the retry service's active set and risk double-delivery).
  TextColumn get recipientWrapStatus => text().named('recipient_wrap_status')();

  /// Status of the self-addressed gift-wrap publish: same enum as
  /// `recipient_wrap_status`. The `false` value of
  /// `NIP17SendResult.selfWrapPublished` flips this to `failed`; a row
  /// with `recipient: sent, self: failed` is the partial-delivery state
  /// from #3909 / #3902.
  TextColumn get selfWrapStatus => text().named('self_wrap_status')();

  /// Recipient gift-wrap event id (kind 1059) once published. Null while
  /// `recipient_wrap_status` is `pending` or `failed`, unless the fallback
  /// pool accepted a wrap while the recipient's inbox was unreadable: that
  /// held attempt records the wrap's id, so a retry does not publish another
  /// while the inbox stays unreadable (#10012).
  TextColumn get recipientWrapEventId =>
      text().nullable().named('recipient_wrap_event_id')();

  /// Self gift-wrap event id (kind 1059) once published. Null while
  /// `self_wrap_status` is `pending` or `failed`.
  TextColumn get selfWrapEventId =>
      text().nullable().named('self_wrap_event_id')();

  /// How many publish attempts this row has survived. Caps growth at the
  /// retry policy's max; once exhausted the UI surfaces a manual retry
  /// affordance.
  IntColumn get retryCount =>
      integer().withDefault(const Constant(0)).named('retry_count')();

  /// Last error message from the most recent failed **recipient** wrap
  /// publish. `null` when the recipient wrap has never failed or when the
  /// most recent recipient transition was a success.
  ///
  /// Stored independently of [selfWrapLastError] because the two wraps
  /// fail for different reasons (e.g. recipient relay rejected the
  /// kind-1059 vs ephemeral self-relay timeout) — collapsing both into a
  /// single column would silently overwrite one cause with the other on
  /// the second failure and starve the retry service of useful diagnostics.
  TextColumn get recipientWrapLastError =>
      text().nullable().named('recipient_wrap_last_error')();

  /// Last error message from the most recent failed **self** wrap
  /// publish. Same lifecycle and rationale as [recipientWrapLastError];
  /// kept in its own column so a recipient failure followed by a self
  /// failure preserves both reasons.
  TextColumn get selfWrapLastError =>
      text().nullable().named('self_wrap_last_error')();

  /// Wall-clock timestamp of the most recent publish attempt. Drives
  /// the retry service's backoff scheduling.
  DateTimeColumn get lastAttemptAt =>
      dateTime().nullable().named('last_attempt_at')();

  /// Wall-clock timestamp of the row's creation. Used to order the queue
  /// when retrying.
  DateTimeColumn get queuedAt => dateTime().named('queued_at')();

  /// Hex pubkey of the account that queued this send. Mirrors
  /// `direct_messages.owner_pubkey` for multi-account isolation.
  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// Durable, collision-proof identity of one send invocation. A 1:1 send has
  /// one unique value; `sendGroupMessage` stamps one shared value on every
  /// per-recipient sibling. It separates same-second identical sends and lets
  /// group persistence dedup, optimistic grouping, sibling lookup, and
  /// cancellation use an exact value. NULL only for legacy rows. See
  /// `DirectMessages.sendBatchId`.
  TextColumn get sendBatchId => text().nullable().named('send_batch_id')();

  /// The app environment the DM was queued in: `production`, `staging`,
  /// `poc` or `local`. The retry service resends only rows from the current
  /// environment, so a DM still held when someone switches environment is
  /// never sent to, or scored as delivered on, the other environment's
  /// relays (#10148). Null for rows queued before v22; those retry anywhere.
  TextColumn get environment => text().nullable()();

  /// The signed recipient gift wrap (kind 1059, as JSON) of the latest attempt
  /// that wrote it to a relay but heard no `OK` in time (#8441). A relay can
  /// still have accepted it, so the next attempt re-sends this same event:
  /// a relay that holds it answers `OK` without storing a second wrap. Null
  /// until an attempt goes unconfirmed; cleared when a relay refuses the wrap
  /// for a reason sending it again cannot get past.
  /// Separate from [recipientWrapEventId], which records a wrap the fallback
  /// pool did accept while the recipient's inbox was unreadable (#10012).
  TextColumn get unconfirmedRecipientWrapJson =>
      text().nullable().named('unconfirmed_recipient_wrap_json')();

  /// Suppresses the legacy kind-4 copy on every attempt, including a replay
  /// after restart.
  BoolColumn get skipNip04Fallback => boolean()
      .named('skip_nip04_fallback')
      .withDefault(const Constant(false))();

  /// Whether the share sheet queued this send. Every attempt, including a
  /// replay after restart, rechecks that the share sheet would still offer
  /// the recipient.
  BoolColumn get isVideoShare =>
      boolean().named('is_video_share').withDefault(const Constant(false))();

  /// The signed self-addressed gift wrap (kind 1059, as JSON) of the latest
  /// attempt whose own copy no relay accepted (#11524). A relay may still hold
  /// it, so the next attempt sends this same event again: a relay that has it
  /// answers `OK` without storing a second copy. Null until an own copy goes
  /// unaccepted; cleared when a relay refuses it for a reason sending it again
  /// cannot get past, and ignored once the own copy is sent. Separate from
  /// [unconfirmedRecipientWrapJson], the recipient's.
  TextColumn get unconfirmedSelfWrapJson =>
      text().nullable().named('unconfirmed_self_wrap_json')();

  @override
  Set<Column> get primaryKey => {id};

  List<Index> get indexes => [
    Index(
      'idx_outgoing_dms_owner_conversation',
      'CREATE INDEX IF NOT EXISTS idx_outgoing_dms_owner_conversation '
          'ON outgoing_dms (owner_pubkey, conversation_id, created_at DESC)',
    ),
    Index(
      'idx_outgoing_dms_owner_recipient_status',
      'CREATE INDEX IF NOT EXISTS idx_outgoing_dms_owner_recipient_status '
          'ON outgoing_dms (owner_pubkey, recipient_wrap_status)',
    ),
    Index(
      'idx_outgoing_dms_owner_self_status',
      'CREATE INDEX IF NOT EXISTS idx_outgoing_dms_owner_self_status '
          'ON outgoing_dms (owner_pubkey, self_wrap_status)',
    ),
    Index(
      'idx_outgoing_dms_queued_at',
      'CREATE INDEX IF NOT EXISTS idx_outgoing_dms_queued_at '
          'ON outgoing_dms (queued_at)',
    ),
  ];
}

/// Durable, single-row-per-user slot for a profile/username save whose
/// kind-0 publish has not yet been confirmed by a relay.
///
/// Kind 0 is replaceable and one-per-user, so at most one row exists per
/// account — a re-save replaces the row (latest intent wins). The
/// `ProfileSaveRetryService` re-drives this slot on app-foreground and on
/// connectivity/relay-reconnect until a relay confirms the publish, then
/// deletes the row. Fixes #3161: a save attempted while the relay pool is
/// disconnected is delivered when connectivity returns, instead of failing
/// permanently and stranding a claimed-but-unadvertised divine.video username.
@DataClassName('PendingProfileSaveRow')
class PendingProfileSaves extends Table {
  @override
  String get tableName => 'pending_profile_saves';

  /// Owner hex pubkey. Primary key → exactly one pending save per account.
  TextColumn get userPubkey => text().named('user_pubkey')();

  /// Serialized `PendingProfileSave` payload (every `saveProfileEvent` field
  /// the user submitted). Authoritative source for the re-drive.
  TextColumn get payloadJson => text().named('payload_json')();

  /// Whether the divine.video username claim already returned 200 for this
  /// payload, so re-drives skip the (idempotent) HTTP claim round-trip.
  /// Always `true` for saves with no divine.video username to claim
  /// (external NIP-05, or no NIP-05 change).
  BoolColumn get claimConfirmed =>
      boolean().withDefault(const Constant(false)).named('claim_confirmed')();

  /// `pending` | `syncing` | `failed`. Stored as a string for readable
  /// dumps; the DAO throws on an unrecognised value rather than coercing it
  /// back to `pending`.
  TextColumn get status => text().withDefault(const Constant('pending'))();

  /// Publish attempts survived. Backoff caps growth at the policy max; once
  /// exhausted the row moves to `failed` and the UI surfaces a retry.
  IntColumn get retryCount =>
      integer().withDefault(const Constant(0)).named('retry_count')();

  /// Wall-clock timestamp of the most recent publish attempt. Drives the
  /// retry service's backoff scheduling. Null until the first attempt.
  DateTimeColumn get lastAttemptAt =>
      dateTime().nullable().named('last_attempt_at')();

  /// Wall-clock timestamp the row was queued.
  DateTimeColumn get queuedAt => dateTime().named('queued_at')();

  /// Last publish error message, for diagnostics. Null when the most recent
  /// transition was not a failure.
  TextColumn get lastError => text().nullable().named('last_error')();

  /// Immutable per-enqueue token stamped fresh on every `upsert` (a new save
  /// or a manual retry). A background re-drive captures it at read time and
  /// guards every mutation with it, so a newer save that replaces this row
  /// while an older drive is awaiting relay work is never cleared or
  /// reclassified by that stale drive — latest intent wins (#3161 review).
  /// Empty string only on legacy rows written before this column existed.
  TextColumn get generation => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {userPubkey};
}

/// Durable queue of finalized video view events awaiting relay publish.
@DataClassName('PendingViewEventRow')
class PendingViewEvents extends Table {
  @override
  String get tableName => 'pending_view_events';

  TextColumn get id => text()();

  TextColumn get videoId => text().named('video_id')();

  TextColumn get videoPubkey => text().named('video_pubkey')();

  TextColumn get videoVineId => text().nullable().named('video_vine_id')();

  /// The video's addressable `d` tag.
  ///
  /// A kind 22236 view event addresses its subject by `kind:pubkey:d-tag`, so
  /// a queued row without this can never be published. Schema v4 copies a
  /// distinct pre-existing `video_vine_id` into this column; later nulls stay
  /// null and the sweep discards them.
  TextColumn get videoAddressableDTag =>
      text().nullable().named('video_addressable_d_tag')();

  /// The original NIP-71 video event kind, when known.
  IntColumn get videoEventKind =>
      integer().nullable().named('video_event_kind')();

  TextColumn get userPubkey => text().named('user_pubkey')();

  IntColumn get watchDurationMs => integer().named('watch_duration_ms')();

  IntColumn get totalDurationMs =>
      integer().nullable().named('total_duration_ms')();

  IntColumn get loopCount => integer().nullable().named('loop_count')();

  /// Exact loop credit of an `end` row, zero included.
  ///
  /// Null on `start` rows and on rows queued before this column existed,
  /// whose replay derives loops as it did when they were queued.
  RealColumn get creditedLoops => real().nullable().named('credited_loops')();

  /// Two-phase reporting phase: `start` or `end`.
  ///
  /// NULL marks a pre-phase queued row: a legacy end-of-session event that
  /// must replay WITHOUT a phase tag so the relay still counts its view.
  /// A `start` row carries no watch time; an `end` row contributes loops
  /// only — the relay counts the view on the matching `start` row.
  TextColumn get phase => text().nullable().named('phase')();

  /// Version of the build that recorded the view (#9077).
  ///
  /// The healthy path flushes a row immediately, so the published `version`
  /// tag normally matches the recording build. A failed row can outlive an
  /// app update, and replaying it with the successor's runtime version would
  /// understate the release that dropped the view and inflate the one that
  /// restored publishing. NULL marks a row queued before this column existed;
  /// such a row replays without a `version` tag, because the build replaying
  /// it is never the build that recorded it.
  TextColumn get appVersion => text().nullable().named('app_version')();

  TextColumn get trafficSource => text().named('traffic_source')();

  TextColumn get sourceDetail => text().nullable().named('source_detail')();

  TextColumn get status => text()();

  IntColumn get retryCount =>
      integer().withDefault(const Constant(0)).named('retry_count')();

  TextColumn get lastError => text().nullable().named('last_error')();

  DateTimeColumn get lastAttemptAt =>
      dateTime().nullable().named('last_attempt_at')();

  DateTimeColumn get createdAt => dateTime().named('created_at')();

  @override
  Set<Column> get primaryKey => {id};

  List<Index> get indexes => [
    Index(
      'idx_pending_view_events_user_status',
      'CREATE INDEX IF NOT EXISTS idx_pending_view_events_user_status '
          'ON pending_view_events (user_pubkey, status)',
    ),
    Index(
      'idx_pending_view_events_created_at',
      'CREATE INDEX IF NOT EXISTS idx_pending_view_events_created_at '
          'ON pending_view_events (created_at)',
    ),
  ];
}

/// Durable queue of content reports awaiting off-device delivery.
///
/// One row per report. The kind-1984 relay publish and the Zendesk ticket each
/// retire independently (`relay_status` / `zendesk_status`), so a report whose
/// relay leg succeeded but whose Zendesk leg is still failing keeps only the
/// Zendesk leg queued. Private moderation intent is saved here before its
/// handoff to the `outgoing_dms` outbox. See #8053.
@DataClassName('PendingReportRow')
class PendingReports extends Table {
  @override
  String get tableName => 'pending_reports';

  /// Matches `ContentReport.reportId`; also passed as the Zendesk `external_id`
  /// (best-effort, REST path only). Zendesk does not upsert on external_id, so
  /// this does not prevent a duplicate on a lost-ACK retry; it lets moderation
  /// tooling merge the rare duplicate by report id.
  TextColumn get reportId => text().named('report_id')();

  TextColumn get userPubkey => text().named('user_pubkey')();

  /// Serialized kind-1984 intent, initially unsigned for offline acceptance.
  /// Delivery saves its signature before publishing and reuses it on retries.
  /// Empty for a private report, which has no relay channel to drive.
  TextColumn get eventJson => text().named('event_json')();

  /// JSON list of target relays for the report, or null for the default set
  /// (and for a private report, which publishes nothing).
  TextColumn get targetRelays => text().nullable().named('target_relays')();

  /// JSON of the Zendesk ticket fields, already redacted at enqueue time.
  /// Empty for a private report, which files no ticket.
  TextColumn get zendeskPayload => text().named('zendesk_payload')();

  /// Private moderation-DM intent, redacted before storage.
  TextColumn get moderationPayload =>
      text().nullable().named('moderation_payload')();

  TextColumn get moderationStatus =>
      text().withDefault(const Constant('done')).named('moderation_status')();

  IntColumn get moderationAttempts =>
      integer().withDefault(const Constant(0)).named('moderation_attempts')();

  /// `pending` | `done` | `deadLetter` (parsed throw-on-unknown).
  TextColumn get relayStatus => text().named('relay_status')();

  TextColumn get zendeskStatus => text().named('zendesk_status')();

  IntColumn get relayAttempts =>
      integer().withDefault(const Constant(0)).named('relay_attempts')();

  IntColumn get zendeskAttempts =>
      integer().withDefault(const Constant(0)).named('zendesk_attempts')();

  TextColumn get lastError => text().nullable().named('last_error')();

  DateTimeColumn get lastAttemptAt =>
      dateTime().nullable().named('last_attempt_at')();

  DateTimeColumn get createdAt => dateTime().named('created_at')();

  @override
  Set<Column> get primaryKey => {reportId};
}

/// Durable queue of product analytics events awaiting ingest publish.
@DataClassName('PendingProductEventRow')
class PendingProductEvents extends Table {
  @override
  String get tableName => 'pending_product_events';

  TextColumn get id => text()();

  TextColumn get eventName => text().named('event_name')();

  TextColumn get payloadJson => text().named('payload_json')();

  TextColumn get status => text()();

  IntColumn get attemptCount =>
      integer().withDefault(const Constant(0)).named('attempt_count')();

  DateTimeColumn get nextAttemptAt =>
      dateTime().nullable().named('next_attempt_at')();

  TextColumn get lastError => text().nullable().named('last_error')();

  DateTimeColumn get createdAt => dateTime().named('created_at')();

  /// Hex pubkey of the account that produced this event.
  ///
  /// The flush signs the batch with the *current* account's NIP-98 token, so
  /// events are filtered to the current owner at flush time — otherwise a
  /// logout/login as a different account would publish the prior account's
  /// queued events under the new account's signature. NULL for legacy rows
  /// enqueued before this column existed; those flush under whoever is active.
  TextColumn get ownerPubkey => text().nullable().named('owner_pubkey')();

  @override
  Set<Column> get primaryKey => {id};

  List<Index> get indexes => [
    Index(
      'idx_pending_product_events_status_next_attempt',
      'CREATE INDEX IF NOT EXISTS '
          'idx_pending_product_events_status_next_attempt '
          'ON pending_product_events (status, next_attempt_at)',
    ),
    Index(
      'idx_pending_product_events_owner',
      'CREATE INDEX IF NOT EXISTS idx_pending_product_events_owner '
          'ON pending_product_events (owner_pubkey, status, next_attempt_at)',
    ),
    Index(
      'idx_pending_product_events_created_at',
      'CREATE INDEX IF NOT EXISTS idx_pending_product_events_created_at '
          'ON pending_product_events (created_at)',
    ),
  ];
}

/// Durable queue of gift-wrap (kind 1059) events that failed NIP-44
/// decryption — e.g. a transient Keycast RPC failure while the one-time
/// history drain processes a burst of gift wraps for a remote-signer
/// account. Persisting the raw, still-encrypted event lets a later
/// `DmRepository.retryPendingDecryptions` pass recover the conversation
/// without re-fetching from the relay, so flaky remote-signer decryption
/// never permanently loses a chat. See #5202.
@DataClassName('PendingGiftWrapRow')
class PendingGiftWraps extends Table {
  @override
  String get tableName => 'pending_gift_wraps';

  /// The kind 1059 gift-wrap event id (outer). Dedup key with [ownerPubkey].
  TextColumn get giftWrapId => text().named('gift_wrap_id')();

  /// Recipient pubkey this wrap was addressed to (multi-account scope).
  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// The raw gift-wrap event JSON, replayed through the decrypt pipeline.
  TextColumn get rawJson => text().named('raw_json')();

  /// Outer gift-wrap `created_at` (unix seconds). Ordering only — NIP-17
  /// randomizes it, so it is not the true message time.
  IntColumn get createdAt => integer().named('created_at')();

  /// Number of decryption attempts so far. Retries stop at a cap so a
  /// permanently-undecryptable wrap cannot loop forever.
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// Last attempt time (unix seconds), informational.
  IntColumn get lastAttemptAt =>
      integer().nullable().named('last_attempt_at')();

  @override
  Set<Column> get primaryKey => {giftWrapId, ownerPubkey};

  List<Index> get indexes => [
    Index(
      'idx_pending_gift_wraps_owner_attempts',
      'CREATE INDEX IF NOT EXISTS idx_pending_gift_wraps_owner_attempts '
          'ON pending_gift_wraps (owner_pubkey, attempts)',
    ),
  ];
}

/// Ledger of gift-wrap ids that have already been terminally processed, so a
/// relay re-delivering the same kind-1059 wrap never re-decrypts it.
///
/// Text/file messages (kind 14/15) already dedup via
/// [DirectMessages.giftWrapId]; this table covers the outcomes that write no
/// message row — reactions (kind 7), reaction/deletion (kind 5), unsupported
/// kinds, cross-protocol duplicates, and degenerate participant sets — which
/// otherwise re-decrypted on every launch (a serial remote-signer RPC each).
/// See #5452.
class ProcessedGiftWraps extends Table {
  @override
  String get tableName => 'processed_gift_wraps';

  /// The kind 1059 gift-wrap event id (outer), or the event id of a suppressed
  /// kind 4. Dedup key.
  ///
  /// Unique per [ownerPubkey], not per device. A wrap is addressed to one
  /// recipient, but a kind 4 is shared by both ends, so with both accounts on
  /// this device each one records its own outcome for the id and must find it
  /// again: a message dual-sent as NIP-17 and kind 4 is merged into one row,
  /// and an account that cannot remember having done so stores the kind 4 a
  /// second time on the next replay (#6645).
  TextColumn get giftWrapId => text().named('gift_wrap_id')();

  /// When the wrap was terminally processed (unix seconds).
  ///
  /// Retention: unbounded while the account is active. The history drain reads
  /// this ledger to avoid re-decrypting terminal outcomes on later drains;
  /// pruning an old row would make those wraps eligible for decryption again.
  IntColumn get processedAt => integer().named('processed_at')();

  /// Hex public key of the account that processed this wrap.
  ///
  /// Part of the primary key, so NOT NULL with an empty-string default: SQLite
  /// compares NULLs as distinct inside a unique key, which would stop two
  /// ownerless rows for one id from collapsing. `''` is the legacy sentinel
  /// `direct_messages` already uses, and rows written before v32 are backfilled
  /// to it. Cleanup and lookups treat it as the account's own.
  TextColumn get ownerPubkey =>
      text().withDefault(const Constant('')).named('owner_pubkey')();

  /// Verified inbound rumor referenced by a second wrap for the same message.
  /// Terminal outcomes without a navigable message keep this NULL.
  TextColumn get verifiedMessageId =>
      text().nullable().named('verified_message_id')();

  @override
  Set<Column> get primaryKey => {giftWrapId, ownerPubkey};
}

/// Account-lifetime dismissal state independent of cached conversation rows.
/// Retained until Restore, a new message, or explicit account-data deletion;
/// Ordinary sign-out and switching accounts leave the owner-scoped rows intact.
class ConversationDismissals extends Table {
  TextColumn get conversationId => text()();
  TextColumn get ownerPubkey => text()();

  /// Latest message time when dismissed, not wall-clock time. Older relay
  /// history cannot undo dismissal, even when the conversation is rebuilt.
  /// In a moderation chat, the latest message from someone else.
  IntColumn get boundaryTimestamp => integer()();

  /// IDs already stored at or after the boundary, including soft-deleted rows.
  /// This distinguishes replay from a distinct message in the same second, and
  /// covers the user's own later messages in a moderation chat.
  TextColumn get knownMessageIds => text().withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {conversationId, ownerPubkey};
}

/// Owner-scoped record of a conversation the user removed locally.
///
/// Relay history is replayable, so deleting the conversation and message rows
/// alone would make old NIP-17 and NIP-04 events eligible for ingestion again.
/// The timestamp suppresses history through the removal instant while still
/// allowing a genuinely newer message to reopen a one-to-one. A group the user
/// left stays out until they write in it again ([rejoinedAt]).
class RemovedConversations extends Table {
  @override
  String get tableName => 'removed_conversations';

  TextColumn get conversationId => text().named('conversation_id')();

  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// Unix timestamp when the user removed the conversation.
  IntColumn get removedAt => integer().named('removed_at')();

  /// Unix timestamp the user wrote in a left group again from, never before
  /// [removedAt], or null while they have not written in it again.
  ///
  /// Other members' messages stamped before it stay suppressed. Removing the
  /// conversation again clears it.
  IntColumn get rejoinedAt => integer().nullable().named('rejoined_at')();

  @override
  Set<Column> get primaryKey => {conversationId, ownerPubkey};
}

/// Owner-scoped ids of the messages and reactions removed with a conversation.
///
/// Removal deletes those rows, so a later NIP-09 kind 5 naming one of them can
/// no longer be resolved against the message or reaction store. Without this
/// record the wrap carrying it is deferred and decrypted again on every
/// subscription until it leaves the relay window. A rumor id is globally
/// unique, so an id found here is exact evidence that the target is gone and
/// the deletion has nothing left to apply. A timestamp or a conversation guess
/// cannot say that, and wrongly settling a deletion loses it for every account
/// on the device. The same evidence keeps a replay from storing the message
/// again: a rumor's `created_at` is chosen by its sender, so the removal
/// instant in [RemovedConversations] alone cannot say it was already removed.
///
/// Retention: unbounded on purpose for the account's lifetime, like
/// [RemovedConversations]. A row is about 150 bytes and exists only for a
/// message the user removed. `RemovedMessageIdsDao.clearAllForUser` empties it
/// when the account's data is deleted; a plain account switch keeps it.
class RemovedMessageIds extends Table {
  @override
  String get tableName => 'removed_message_ids';

  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// Rumor id of a kind 14/15 message or a kind 7 reaction.
  TextColumn get rumorId => text().named('rumor_id')();

  /// Unix timestamp when the owning conversation was removed.
  IntColumn get removedAt => integer().named('removed_at')();

  @override
  Set<Column> get primaryKey => {ownerPubkey, rumorId};
}

/// Durable owner-scoped followers, bounded by each account's follower count.
///
/// Full reconciles prune missing followers through `MyFollowersDao.replaceAll`.
/// Account cleanup and switching clear the departing owner's rows through
/// `MyFollowersDao.clearAllForUser`, called by `UserDataCleanupService`.
class MyFollowers extends Table {
  @override
  String get tableName => 'my_followers';

  TextColumn get ownerPubkey => text().named('owner_pubkey')();
  TextColumn get followerPubkey => text().named('follower_pubkey')();

  /// Unix seconds of the newest known contact list including this owner.
  IntColumn get followedAt => integer().nullable().named('followed_at')();

  /// Unix seconds when the follower was last observed during a sync.
  IntColumn get lastSeenAt => integer().named('last_seen_at')();

  @override
  Set<Column> get primaryKey => {ownerPubkey, followerPubkey};
}

/// Cache of the NIP-39 identity-claims source event per profile.
///
/// One row per viewed profile, mirroring the latest identity event seen on
/// relays. Claims live in kind 10011 since the 2026-02 NIP-39 revision; the
/// verifier web UI publishes kind 10011 only, so kind 0 `i` tags are a
/// legacy fallback for pre-migration profiles (#3936). Rows are refreshed on
/// every profile open (cache+fresh, like `user_profiles`) — same class of
/// viewer-independent public data as [UserProfiles].
///
/// Rows are cleared on logout and account switch
/// (`social_providers.dart`'s `!preserveActiveSession` branch), not kept
/// forever as an earlier version of this doc claimed.
///
/// Retention while signed in: unbounded, deliberately. This table carries
/// no local "cached at" timestamp of its own ([sourceCreatedAt] is the
/// claim event's own age, not cache freshness), so an honest TTL would need
/// a schema migration to add one. Tying eviction to `user_profiles`
/// presence instead was tried and reverted: a row here does not imply a
/// `user_profiles` row exists for the same pubkey — identity claims can be
/// fetched and cached independently of a kind-0 profile fetch (a shipped
/// migration test, `v2 identity_events rows survive the upgrade
/// unstamped`, pins exactly this case) — so that sweep silently deleted
/// still-valid claims for a pubkey whose profile was never cached, with no
/// re-fetch trigger to recover them. Growth is bounded in practice by
/// session length and by the (usually small) subset of viewed profiles
/// that publish NIP-39 identity claims at all.
@DataClassName('IdentityEventRow')
class IdentityEvents extends Table {
  @override
  String get tableName => 'identity_events';

  /// Hex pubkey of the profile the identity event belongs to.
  TextColumn get pubkey => text()();

  /// JSON-encoded `List<List<String>>` of the event's `i` tags only.
  TextColumn get tagsJson => text().named('tags_json')();

  /// Which event kind the tags came from: 10011 (current spec) or 0
  /// (legacy fallback).
  IntColumn get sourceKind => integer().named('source_kind')();

  /// `created_at` of the kind-10011 event [tagsJson] was taken from.
  ///
  /// Null for a kind-0 fallback row and for rows written before this column
  /// existed. Kind 10011 is replaceable, so this is what lets a later read be
  /// recognised as behind: an event older than the one a row was built from
  /// cannot be the current state of the profile, it is a relay that has not
  /// caught up. The write path refuses to publish on such a base instead of
  /// replacing the event with a set that predates what this device has
  /// already seen (#7081).
  IntColumn get sourceCreatedAt =>
      integer().nullable().named('source_created_at')();

  /// Event id that goes with [sourceCreatedAt], for the NIP-01 same-second
  /// tie (lowest id wins). Null under exactly the same conditions.
  TextColumn get sourceEventId => text().nullable().named('source_event_id')();

  @override
  Set<Column> get primaryKey => {pubkey};
}

/// Persistent cache of NIP-39 identity-claim verification verdicts.
///
/// One row per profile holding the set of claims the verifier confirmed,
/// as a JSON list of `{platform, identity, proof}` tuples. Only
/// `verified: true` results are ever persisted — negative results are not
/// cached because the verifier returns rate-limit and "couldn't check right
/// now" answers as HTTP-200 `verified: false` bodies that must never be frozen
/// locally (#3936).
///
/// Freshness is anchored on the verifier's own `checked_at`:
/// [checkedAtFloor] is the minimum `checked_at` across the batch, and the
/// entry counts as fresh until `checkedAtFloor + 24h` — the verifier's
/// server-side TTL for verified results. Stale entries are re-verified on
/// the next profile open (stale-while-revalidate), not deleted on
/// staleness alone.
///
/// Rows are cleared on logout and account switch
/// (`social_providers.dart`'s `!preserveActiveSession` branch) — unlike
/// [Nip05Verifications], which an earlier version of this doc wrongly
/// analogised to.
///
/// Retention while signed in: unbounded, deliberately, for the same reason
/// as [IdentityEvents] — no local "cached at" column to drive an
/// independent TTL, and tying eviction to `user_profiles` presence risks
/// deleting still-valid verification data for a pubkey whose profile was
/// never cached. See [IdentityEvents] for the fuller reasoning.
@DataClassName('IdentityVerificationRow')
class IdentityVerifications extends Table {
  @override
  String get tableName => 'identity_verifications';

  /// Hex pubkey of the profile the verified claims belong to.
  TextColumn get pubkey => text()();

  /// JSON-encoded list of verified claim objects
  /// `{"platform": ..., "identity": ..., "proof": ...}`.
  ///
  /// Proof participates in cache matching: a rotated proof no longer
  /// matches its snapshot entry, so the claim re-verifies instead of
  /// serving a stale verdict.
  TextColumn get verifiedClaimsJson => text().named('verified_claims_json')();

  /// Minimum verifier `checked_at` (unix seconds) across the verified
  /// batch. Freshness = `checkedAtFloor + 24h > now`.
  IntColumn get checkedAtFloor => integer().named('checked_at_floor')();

  @override
  Set<Column> get primaryKey => {pubkey};
}

/// Unbounded seen-video set — id + last-seen timestamp only.
///
/// Rich engagement metrics (loops, watch durations) stay in the bounded
/// SharedPreferences `seen_video_metrics` JSON blob (1000 entries). This
/// table holds the minimal membership needed for `wasSeenRecently` so heavy
/// viewers (p90 6,458 distinct/30d, max 19,867) don't truncate history and
/// don't pay multi-MB SharedPreferences rewrites on every watch. Indexed
/// on id (PK) for O(1) membership; `lastSeenAt` lets `wasSeenRecently`
/// answer recency without decoding metrics. TTL pruning (~1yr) keeps the
/// table bounded without a hard cap.
///
/// Write path is idempotent upsert (INSERT OR REPLACE) from
/// `SeenVideosService`; read path is `wasSeenRecently(id, within)` via
/// direct lookup. No foreign key — videos may be deleted from the event
/// table but seen history survives.
@DataClassName('SeenVideoRow')
class SeenVideos extends Table {
  @override
  String get tableName => 'seen_videos';

  /// Nostr event id of the seen video (hex).
  TextColumn get videoId => text().named('video_id')();

  /// Unix milliseconds of first-seen (for diagnostics, not filtering).
  IntColumn get firstSeenAt => integer().named('first_seen_at')();

  /// Unix milliseconds of last-seen — the recency signal.
  IntColumn get lastSeenAt => integer().named('last_seen_at')();

  @override
  Set<Column> get primaryKey => {videoId};

  List<Index> get indexes => [
    Index(
      'idx_seen_videos_last_seen_at',
      'CREATE INDEX IF NOT EXISTS idx_seen_videos_last_seen_at '
          'ON seen_videos (last_seen_at DESC)',
    ),
  ];
}

/// Pubkeys the server has reported as having a NIP-62 request to vanish.

///
/// Exists to *honour* an erasure request rather than to retain data about one:
/// it holds an already-public pubkey and a local timestamp, and it is what
/// keeps a deleted account from re-rendering from cache after a restart. The
/// in-memory equivalent would be session-scoped, and the profile row it guards
/// has been deleted, so there is nothing else left to remember the fact.
///
/// Deliberately **not** cleared by `runStartupCleanup` — a vanish does not
/// expire — and deliberately **not** cleared on logout or account switch, since
/// it is a global network fact rather than per-viewer state. Clearing it on an
/// account switch would resurrect vanished profiles for the other account.
///
/// Rows are removed only when the server reports the account as live again
/// (`ProfileRepository._clearVanish`), so a wrong vanish classification is
/// recoverable rather than permanent.
@DataClassName('VanishedProfileRow')
class VanishedProfiles extends Table {
  @override
  String get tableName => 'vanished_profiles';

  /// Hex pubkey of the account that requested deletion.
  TextColumn get pubkey => text()();

  /// When this device first learned the account had vanished.
  ///
  /// First-seen and stable: re-marking an already-recorded pubkey keeps this
  /// value rather than refreshing it.
  DateTimeColumn get detectedAt => dateTime().named('detected_at')();

  @override
  Set<Column> get primaryKey => {pubkey};
}

/// Caption styles the user saved from the video editor's caption style
/// picker (#7742), so a custom look — font, colors, background mode, size
/// and animation — can be applied to captions in later videos.
///
/// A custom caption style otherwise lives inside its draft's caption track and
/// is lost to the next video; this table is the cross-draft home. The style
/// fields are a JSON blob (`CaptionCustomStyle.toJson`), so a new style field
/// is an app-level change rather than a migration.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_saved_caption_style_owner_pubkey '
  'ON saved_caption_styles (owner_pubkey)',
)
@DataClassName('SavedCaptionStyleRow')
class SavedCaptionStyles extends Table {
  @override
  String get tableName => 'saved_caption_styles';

  /// Unique style identifier.
  TextColumn get id => text()();

  /// User-entered display name. Not localized — it is the user's own text.
  TextColumn get name => text()();

  /// JSON-serialized `CaptionCustomStyle` payload.
  TextColumn get style => text()();

  /// Position of this style in the picker (0-based).
  IntColumn get orderIndex =>
      integer().withDefault(const Constant(0)).named('order_index')();

  /// When the style was saved.
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  /// Hex public key of the account that owns this style.
  /// NULL for styles saved before an account was known.
  TextColumn get ownerPubkey => text().nullable().named('owner_pubkey')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Text-overlay looks the user saved from the video editor's timeline
/// (#7742), so a title's font, colors, background mode, alignment, size and
/// enter/leave animation can be applied to text in later videos with one tap.
///
/// The twin of [SavedCaptionStyles] for free-form text layers, which have no
/// style model of their own in the draft: their look lives on the layer. The
/// style fields are a JSON blob (`TitleStyle.toJson`), so a new style field is
/// an app-level change rather than a migration.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_saved_title_style_owner_pubkey '
  'ON saved_title_styles (owner_pubkey)',
)
@DataClassName('SavedTitleStyleRow')
class SavedTitleStyles extends Table {
  @override
  String get tableName => 'saved_title_styles';

  /// Unique style identifier.
  TextColumn get id => text()();

  /// User-entered display name. Not localized — it is the user's own text.
  TextColumn get name => text()();

  /// JSON-serialized `TitleStyle` payload.
  TextColumn get style => text()();

  /// Position of this style in the picker (0-based).
  IntColumn get orderIndex =>
      integer().withDefault(const Constant(0)).named('order_index')();

  /// When the style was saved.
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  /// Hex public key of the account that owns this style.
  /// NULL for styles saved before an account was known.
  TextColumn get ownerPubkey => text().nullable().named('owner_pubkey')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Combinations of video effects the user saved from the video editor's
/// effects editor (#11695), so a signature look, several effects with their
/// intensity, settings and on-beat choice, can be applied to later videos
/// with one tap.
///
/// The third saved-style table beside [SavedCaptionStyles] and
/// [SavedTitleStyles], with the same shape: the effects are a JSON blob
/// (`EffectStyle.toJson`), so a new effect or setting is an app-level change
/// rather than a migration.
///
/// Unbounded on purpose: every row is one the user saved by hand and can
/// delete in the picker, so the table only grows as fast as someone names
/// styles. It is cleared with the account's other styles on destructive
/// sign-out.
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_saved_effect_style_owner_pubkey '
  'ON saved_effect_styles (owner_pubkey)',
)
@DataClassName('SavedEffectStyleRow')
class SavedEffectStyles extends Table {
  @override
  String get tableName => 'saved_effect_styles';

  /// Unique style identifier.
  TextColumn get id => text()();

  /// User-entered display name. Not localized — it is the user's own text.
  TextColumn get name => text()();

  /// JSON-serialized `EffectStyle` payload.
  TextColumn get style => text()();

  /// Position of this style in the picker (0-based).
  IntColumn get orderIndex =>
      integer().withDefault(const Constant(0)).named('order_index')();

  /// When the style was saved.
  DateTimeColumn get createdAt => dateTime().named('created_at')();

  /// Hex public key of the account that owns this style.
  /// NULL for styles saved before an account was known.
  TextColumn get ownerPubkey => text().nullable().named('owner_pubkey')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Outbox of posts scheduled for a future publish time (#3538).
///
/// One row per pre-signed kind-34236 event. The event is signed on the device
/// with `created_at` equal to the chosen publish time, submitted to the relay's
/// hold queue (`POST /api/schedule`), and broadcast by the relay at that time.
/// The app keeps the signed blob so it can retry the submission when it was
/// offline, publish the event itself when it is open at the publish time, and
/// re-sign it for a reschedule. This table is the blob's only home: the
/// future-dated event must never enter the regular publish-retry channel,
/// which would re-broadcast it as "now". The same holds for the events the
/// video points to, such as its sound, which wait in [heldEventsJson] (#12432).
@TableIndex.sql(
  'CREATE INDEX IF NOT EXISTS idx_scheduled_posts_owner_status '
  'ON scheduled_posts (owner_pubkey, status)',
)
@DataClassName('ScheduledPostRow')
class ScheduledPosts extends Table {
  @override
  String get tableName => 'scheduled_posts';

  /// Signed event id. A reschedule signs a new event, so it is a new row.
  TextColumn get eventId => text().named('event_id')();

  /// Hex public key of the account that scheduled the post.
  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// The publish-copy draft holding the video until the post is live.
  TextColumn get draftId => text().named('draft_id')();

  /// The `PendingUpload` whose media the event references, when still known.
  TextColumn get uploadId => text().nullable().named('upload_id')();

  IntColumn get kind => integer()();

  /// Full signed event (`Event.toJson`).
  TextColumn get signedEventJson => text().named('signed_event_json')();

  /// Unix seconds; always equal to the signed event's `created_at`.
  IntColumn get publishAt => integer().named('publish_at')();

  /// NIP-40 expiration relative to the publish time, so a reschedule can
  /// recompute the absolute `expiration` tag. Null when the post never expires.
  IntColumn get expireAfterSecs =>
      integer().nullable().named('expire_after_secs')();

  /// `pendingSubmit` | `scheduled` | `published` | `failed` | `cancelled`
  /// (parsed throw-on-unknown).
  TextColumn get status => text()();

  /// Why the post failed, from the relay or the app.
  TextColumn get failureReason => text().nullable().named('failure_reason')();

  /// Submission attempts made so far; drives the retry backoff.
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  DateTimeColumn get lastAttemptAt =>
      dateTime().nullable().named('last_attempt_at')();

  /// JSON list of the signed events that go public with the post: its sound
  /// and its captions. Null when it has none left to publish.
  TextColumn get heldEventsJson =>
      text().nullable().named('held_events_json')();

  DateTimeColumn get createdAt => dateTime().named('created_at')();

  @override
  Set<Column> get primaryKey => {eventId};
}

/// Account-scoped Concord ciphertext and delivery metadata.
///
/// Values must contain sealed events or non-secret delivery metadata only.
/// The scope identifies the relay and channel; account deletion spans scopes.
/// ConcordRepository keeps the latest 200 delivered wraps in each scope and
/// prunes on restore and ingestion. Pending sends survive until delivered,
/// explicitly expired, or removed with the account.
@DataClassName('ConcordStoreRow')
class ConcordStoreEntries extends Table {
  TextColumn get account => text()();
  TextColumn get scope => text()();
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {account, scope, key};
}

/// Account-owned sound request records, reply jobs and publication checkpoints.
///
/// Retain terminal records while DM history is replayable: dropping a dismissal
/// or fulfillment would replay it as a new pending request. Pending jobs and
/// checkpoints must survive restart and corruption salvage. Account removal
/// calls SoundRequestStateDao.clearAccount via user-data cleanup; ordinary
/// account switches preserve these owner-scoped rows, like the DM outbox.
@DataClassName('SoundRequestStateRow')
class SoundRequestStates extends Table {
  TextColumn get ownerPubkey => text()();
  TextColumn get section => text()();
  TextColumn get recordKey => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {ownerPubkey, section, recordKey};
}

/// Durable account-state fields and signed sources. Kept while the account is
/// known: tombstones and unsent intent cannot be evicted without resurrection.
/// Explicit erasure calls AccountSyncDao.clearAccount; switches preserve rows.
@DataClassName('AccountSyncRecord')
class AccountSyncRecords extends Table {
  TextColumn get ownerPubkey => text()();
  TextColumn get namespace => text()();
  TextColumn get section => text()();
  TextColumn get recordKey => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {ownerPubkey, namespace, section, recordKey};
}

/// Concrete notification reads/outbox. Pending rows never expire; acknowledged
/// overlays are retained only for raw IDs in the current cache membership.
/// NotificationRepository prunes on snapshot replacement and startup hydration.
@DataClassName('NotificationReadRow')
class NotificationReads extends Table {
  TextColumn get ownerPubkey => text()();
  TextColumn get notificationId => text()();
  BoolColumn get pending => boolean()();
  @override
  Set<Column> get primaryKey => {ownerPubkey, notificationId};
}

/// Exact raw membership for cached groups; replaced atomically with read state.
/// NotificationRepository replaces this cache metadata on each snapshot.
@DataClassName('NotificationReadMember')
class NotificationReadMembers extends Table {
  TextColumn get ownerPubkey => text()();
  TextColumn get cacheId => text()();
  TextColumn get notificationId => text()();
  @override
  Set<Column> get primaryKey => {ownerPubkey, cacheId, notificationId};
}

/// Durable session generation. Removal deletes the marker and records in one
/// transaction, preventing an already-started writer from restoring them.
class ChallengeOwners extends Table {
  TextColumn get ownerPubkey => text()();
  TextColumn get generation => text()();
  @override
  Set<Column> get primaryKey => {ownerPubkey};
}

/// Dedicated challenge journals: retained observations, recording contexts,
/// successful video handoffs, reviews and immutable signed outbox records.
/// There is deliberately no nullable or legacy ownership path.
/// Retained observations have repository byte/count bounds. Reviewed context,
/// handoffs and outbox evidence remain until explicit account removal; no TTL
/// may discard undelivered signed work. Future settled-flow cleanup must keep
/// exact recovery/evidence until it is no longer needed. Orphan generations are
/// removed during database repair.
class ChallengeRecords extends Table {
  TextColumn get ownerPubkey => text()();
  TextColumn get generation => text()();
  TextColumn get category => text()();
  TextColumn get recordKey => text()();
  TextColumn get payload => text()();
  TextColumn get signedBody => text().nullable()();
  @override
  Set<Column> get primaryKey => {ownerPubkey, category, recordKey};
}

/// Which side of a DM push ticket a [DmPushTicketEntries] row records.
enum DmPushTicketDirection {
  /// A ticket this account gave a contact, letting them wake its phone.
  issued,

  /// A ticket a contact gave this account, presented when messaging them.
  received,
}

/// Private DM push tickets: the random 32-byte values an account gives each
/// contact allowed to wake its phone, and the ones its contacts gave it.
///
/// A ticket travels inside the encrypted rumor of a 1:1 DM, so this table
/// rebuilds from message history, the owner's self-copies included. Several
/// issued tickets per peer are valid at once, because two devices can mint
/// one before their self-copies sync; the newest received ticket is the one
/// presented.
///
/// Retention: issued rows are bounded by the account's contacts. Received
/// rows are not: any sender of a valid 1:1 message can give the account a
/// ticket, so they grow with correspondents, strangers included. Per sender
/// they are bounded: `DmPushTicketsDao.store` keeps at most
/// `DmPushTicketsDao.maxTicketsPerPeer` rows per owner, peer and direction and
/// drops the oldest. `DmPushTicketsDao.clearAllForUser` deletes an account's
/// rows when it is removed from the device, and
/// `DmPushTicketsDao.deleteForOwnersNotIn` sweeps accounts the device no
/// longer knows; a plain account switch keeps them. Ticket values are secrets
/// and must never reach a log.
@DataClassName('DmPushTicketRow')
class DmPushTicketEntries extends Table {
  @override
  String get tableName => 'dm_push_tickets';

  TextColumn get ownerPubkey => text().named('owner_pubkey')();
  TextColumn get peerPubkey => text().named('peer_pubkey')();
  TextColumn get direction => textEnum<DmPushTicketDirection>()();

  /// 64 lowercase hex characters.
  TextColumn get ticket => text()();

  /// Exact notify endpoint authorized by the issuer. Legacy rows have none.
  TextColumn get notifyUrl => text().nullable()();

  /// First-seen ordering time in Unix seconds. Received rumor times may be
  /// clamped to this device's clock; this is not authenticated policy evidence.
  IntColumn get updatedAt => integer().named('updated_at')();

  /// Earliest authenticated rumor timestamp, without device-clock clamping.
  /// Unknown for historical rows until an authenticated copy supplies it.
  /// This is eligibility evidence, separate from [updatedAt] ordering.
  IntColumn get earliestRumorCreatedAt => integer().nullable()();

  /// True only for tickets freshly minted on this device. Existing and
  /// recovered rows have no local issuance evidence.
  BoolColumn get locallyMinted =>
      boolean().named('locally_minted').withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {ownerPubkey, peerPubkey, direction, ticket};
}

/// The hash of a DM push ticket the account revoked: a tombstone.
///
/// Revoking a ticket deletes its `issued` row from [DmPushTicketEntries] and
/// keeps its hash here. The account publishes these hashes as
/// `dmTicketRevokedHashes` in its encrypted push preferences, so no device can
/// register the ticket again, and a later self-copy, the upgrade backfill or a
/// handoff cannot bring it back on this device. Hashes other devices revoked
/// are recorded here too once read from the published preferences.
///
/// Retention: unbounded on purpose while the account is on the device: one
/// row per ticket the account revoked by blocking, muting, unfollowing,
/// removing a conversation or pruning an old ticket, or that another device
/// published as revoked. Publishing reserves the combined 2400-hash budget
/// for revocations before active hashes. The server permanently stops contact
/// alerts at 2400 retained revocations. Local rows remain past the wire cap so
/// this device never forgets a revocation or reissues its ticket. [revokedAt]
/// orders snapshots for reconciliation. `DmPushTicketsDao.clearAllForUser`
/// deletes an account's rows when it is removed from the device, and
/// `DmPushTicketsDao.deleteForOwnersNotIn` sweeps accounts the device no
/// longer knows. Salvage copies the table: a revocation not yet published has
/// no other copy.
@DataClassName('DmPushTicketRevocationRow')
class DmPushTicketRevocations extends Table {
  @override
  String get tableName => 'dm_push_ticket_revocations';

  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// The hash the push service registers for the ticket, as `DmPushTickets`
  /// computes it: 22 unpadded base64url characters.
  TextColumn get ticketHash => text().named('ticket_hash')();

  /// Unix seconds of the revocation: when this device revoked the ticket, or
  /// when the event that published another device's revocation was created.
  IntColumn get revokedAt => integer().named('revoked_at')();

  @override
  Set<Column> get primaryKey => {ownerPubkey, ticketHash};
}

/// Where the hidden handoff of an account's DM push ticket to one contact
/// stands: which ticket was handed over, when, how often it was resent, and
/// whether the contact's client is known to keep tickets.
///
/// A handoff is a gift-wrapped kind-30078 rumor that carries a ticket outside
/// a message, so a contact who writes first can alert the account. Its queue
/// row lives in `outgoing_dms`; this row is the scheduler's memory of it.
/// [queuedAt] is what the daily limit counts: one row per contact, so each
/// contact counts at most once in a rolling day. A ticket is sent at most
/// once plus the length of the resend schedule, whether or not it arrives.
///
/// Retention: one row per contact the account handed a ticket to or has a
/// revocation waiting for, and one per sender, a stranger included, whose
/// 1:1 message to it carried a ticket. Unbounded on purpose while the
/// account is on the device: it grows with correspondents, and each row is a
/// few short columns. `DmPushTicketsDao.clearAllForUser`
/// deletes an account's rows when it is removed from the device, and
/// `DmPushTicketsDao.deleteForOwnersNotIn` sweeps accounts the device no
/// longer knows. Salvage keeps the table: it holds hashes, never a ticket,
/// and a revocation still waiting to be judged has no other copy.
@DataClassName('DmPushTicketHandoffRow')
class DmPushTicketHandoffs extends Table {
  @override
  String get tableName => 'dm_push_ticket_handoffs';

  TextColumn get ownerPubkey => text().named('owner_pubkey')();
  TextColumn get peerPubkey => text().named('peer_pubkey')();

  /// The hash of the ticket last handed over, as `DmPushTickets.hashOf`
  /// computes it. Never the ticket itself. `null` while none was.
  TextColumn get ticketHash => text().nullable().named('ticket_hash')();

  /// Unix seconds of the latest known send of [ticketHash]: when this device
  /// last queued it, first send or resend, or when another device's
  /// self-copy shows it was sent, whichever is later. It serves twice: the
  /// daily limit counts it, and the resend count of another device's sends
  /// is worked out from it.
  IntColumn get queuedAt => integer().nullable().named('queued_at')();

  /// Unix seconds when the first handoff of [ticketHash] was queued. A
  /// handoff that never reached the contact is sent again on the resend
  /// schedule, counted from here.
  IntColumn get firstQueuedAt =>
      integer().nullable().named('first_queued_at')();

  /// Unix seconds of the earliest known delivery of [ticketHash] to a relay
  /// of the contact, on any of the account's devices. The resend schedule
  /// counts from it.
  IntColumn get deliveredAt => integer().nullable().named('delivered_at')();

  /// How many times the handoff of [ticketHash] was sent again after its
  /// first send, delivered or not, on any device. Capped by the resend
  /// schedule's length.
  IntColumn get resends => integer().withDefault(const Constant(0))();

  /// Unix seconds when a message from the contact first carried a ticket:
  /// their client keeps tickets, so no resend is needed.
  IntColumn get capableAt => integer().nullable().named('capable_at')();

  /// Unix seconds since when the contact's tickets wait to be revoked unless
  /// they still qualify. An unfollow, a follow that rolled back, a removed
  /// conversation or the unfollow sweep asked, and it could not be told: the
  /// block list was not known, the follow list was not settled, or a text
  /// message to the contact was still being sent. A removed conversation
  /// also records it in its own transaction, so it waits when the check
  /// after the removal fails or never runs. The earliest time is kept.
  /// Checked again whenever one of those changes, and cleared once it can be
  /// told. `null` when nothing waits.
  IntColumn get revocationCheckSince =>
      integer().nullable().named('revocation_check_since')();

  /// Latest Unix second through which this peer's historical issuance has
  /// been revoked. Null until the first such revocation.
  IntColumn get hardRevokedThrough =>
      integer().nullable().named('hard_revoked_through')();

  @override
  Set<Column> get primaryKey => {ownerPubkey, peerPubkey};
}

/// The retry state of one DM alert request: the exact request a sender's
/// client posts so the Divine relay alerts the recipient of one outgoing gift
/// wrap, and what it still waits for.
///
/// A credential. [requestBody] carries the push ticket the recipient gave
/// this account, and [proofJson] is a NIP-98 proof the wrap's ephemeral key
/// signed, which authorizes the request until the relay's proof age runs out.
/// Neither may reach a log, analytics or a crash report. Like the tickets in
/// [DmPushTicketEntries], both are plain column values, covered only by the
/// database file's at-rest encryption. Native platforms encrypt that file,
/// except on a launch whose move of an older plaintext file to encryption
/// failed and waits for the next launch. A web or test database is not
/// encrypted.
///
/// A row is written when a recipient wrap that carries a proof is kept for a
/// retry, when the Divine relay acknowledges that wrap, and in the transaction
/// that finalizes its delivery. It is sent once [delivered] and [divineAcked]
/// are both set. A retry of the same wrap reuses the stored bytes; a
/// replacement wrap gets its own row.
///
/// Retention: removed on a terminal answer from the relay, when the request
/// can no longer be proven (delivered with no ACK when the watch ended), when
/// its queued DM ends without delivery (every `OutgoingDmsDao` delete takes the
/// undelivered requests of the rows it deletes), and by
/// `DmNotifyRequestsDao.deleteExpired` from `AppDatabase.runStartupCleanup`
/// once [expiresAt] passes, which is set inside the relay's proof lifetime.
/// `DmNotifyRequestsDao.clearAllForUser` and
/// `DmNotifyRequestsDao.deleteForOwnersNotIn` run with the push-ticket
/// cleanup when an account leaves the device. Salvage drops the table: a lost
/// request costs one alert, never a message.
@DataClassName('DmNotifyRequestRow')
class DmNotifyRequests extends Table {
  @override
  String get tableName => 'dm_notify_requests';

  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// The id of the recipient gift wrap the request names.
  TextColumn get wrapId => text().named('wrap_id')();

  /// The `outgoing_dms` row the wrap was built for, or `null` for a send that
  /// has none.
  TextColumn get outgoingId => text().nullable().named('outgoing_id')();

  /// The exact request body bytes the proof's `payload` tag hashes.
  TextColumn get requestBody => text().named('request_body')();

  /// The signed NIP-98 proof (kind 27235) exactly as built, as JSON.
  TextColumn get proofJson => text().named('proof_json')();

  /// Unix seconds after which the request is deleted unsent.
  IntColumn get expiresAt => integer().named('expires_at')();

  /// Whether the recipient wrap's delivery was finalized.
  BoolColumn get delivered =>
      boolean().named('delivered').withDefault(const Constant(false))();

  /// Whether the Divine notify relay answered `OK true` for the wrap.
  BoolColumn get divineAcked =>
      boolean().named('divine_acked').withDefault(const Constant(false))();

  /// How many times the request was posted.
  IntColumn get attempts =>
      integer().named('attempts').withDefault(const Constant(0))();

  /// Unix seconds until which a watch for the Divine relay's `OK` may still
  /// be running for this wrap, possibly in another repository instance. A
  /// delivered request without an ACK is not discarded before then, unless
  /// this process saw its watch end. `null`, which counts as a watch that
  /// has ended, is left only on a row a development build stored before the
  /// column existed: every request the repository stores sets it.
  IntColumn get ackWatchUntil =>
      integer().nullable().named('ack_watch_until')();

  @override
  Set<Column> get primaryKey => {ownerPubkey, wrapId};
}

/// When each account last visited other people's profiles, so the profile card
/// can show what someone posted since.
///
/// Local only: nothing is published about a visit. Rows are kept across an
/// account switch, since every read names its owner, and are deleted when the
/// account leaves the device. They expire after a
/// year (`ProfileVisitsDao.deleteExpired`, called from
/// `AppDatabase.runStartupCleanup`).
@DataClassName('ProfileVisitRow')
class ProfileVisits extends Table {
  @override
  String get tableName => 'profile_visits';

  /// Hex public key of the account that made the visit.
  TextColumn get ownerPubkey => text().named('owner_pubkey')();

  /// Hex public key of the person visited.
  TextColumn get profilePubkey => text().named('profile_pubkey')();

  /// Unix milliseconds of the latest visit.
  IntColumn get visitedAt => integer().named('visited_at')();

  @override
  Set<Column> get primaryKey => {ownerPubkey, profilePubkey};
}

/// First playback of a publication, scoped to the viewer. The addressable
/// video key survives edits, unlike the revision's event id.
@DataClassName('AuthorVideoWatch')
class AuthorVideoWatches extends Table {
  TextColumn get ownerPubkey => text()();
  TextColumn get authorPubkey => text()();
  TextColumn get videoKey => text()();
  IntColumn get watchedAt => integer()();

  @override
  Set<Column> get primaryKey => {ownerPubkey, authorPubkey, videoKey};
}
