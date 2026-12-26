// ABOUTME: Data Access Object for NIP-17 direct message persistence.
// ABOUTME: Provides CRUD operations for decrypted DM storage and
// ABOUTME: conversation-scoped queries with reactive streams.
// ABOUTME: All queries are scoped by ownerPubkey for multi-account isolation.

import 'package:db_client/db_client.dart';
import 'package:db_client/src/database/daos/held_pool_wraps.dart';
import 'package:db_client/src/database/daos/outgoing_wrap_status_parser.dart';
import 'package:drift/drift.dart';

part 'direct_messages_dao.g.dart';

/// Which arrival protocol a stored `direct_messages` row must have for
/// [DirectMessagesDao.hasMatchingMessage] to treat it as a duplicate.
///
/// This is not `Conversations.dmProtocol`, which classifies a whole
/// *conversation* for send routing. This names one stored *row*, and it is
/// derived rather than stored: the NIP-04 receive path writes the wire event
/// id into both `id` and `gift_wrap_id`, while every NIP-17 path writes a
/// rumor id distinct from its gift-wrap id.
enum DmDedupCounterpart {
  /// Only a row that arrived over NIP-04 counts. Asked by the NIP-17 receive
  /// path: a near-identical row from its *own* protocol is a genuine earlier
  /// message, not this one.
  nip04Copy,

  /// Only a row that arrived over NIP-17 counts. Mirror of [nip04Copy], asked
  /// by the NIP-04 receive path.
  nip17Copy,

  /// No arrival constraint. For the self-send paths that match the user's own
  /// persisted message rather than a cross-protocol twin.
  unconstrained,
}

/// What the local outbox and verified recipient acknowledgment establish.
enum DmDeliveryState {
  /// Queued or retrying, including after a failure caused by being offline.
  queued,

  /// A fallback-pool relay holds the wrap while the recipient's inbox is
  /// unreadable.
  held,

  /// The recipient's route accepted the wrap in this environment.
  accepted,

  /// The last attempt failed and may be retried.
  failed,

  /// Stopped, blocked, or neither a live outbox row nor an acceptance mark.
  cancelled,
}

/// Minimal routing evidence read atomically for a single account and wrap.
typedef DmWrapRecord = ({
  bool hasLedger,
  bool hasAlias,
  String? messageId,
  String? conversationId,
  String? sender,
  String? participantsJson,
  bool isDeleted,
  bool isHidden,
  bool hasSent,
});

@DriftAccessor(tables: [DirectMessages])
class DirectMessagesDao extends DatabaseAccessor<AppDatabase>
    with _$DirectMessagesDaoMixin {
  DirectMessagesDao(super.attachedDatabase);

  /// Records that the recipient's route accepted [rumorId] in [environment].
  ///
  /// Marks the sender's own row for the rumor, including a self-copy that
  /// history sync inserted before this device's publish settled.
  Future<void> markRecipientAccepted({
    required String ownerPubkey,
    required String rumorId,
    required String environment,
  }) async {
    await (update(directMessages)..where(
          (row) =>
              row.ownerPubkey.equals(ownerPubkey) &
              row.senderPubkey.equals(ownerPubkey) &
              row.id.equals(rumorId),
        ))
        .write(
          DirectMessagesCompanion(
            recipientAcceptedEnvironment: Value(environment),
          ),
        );
  }

  /// Emits the [DmDeliveryState] of [rumorId] for [ownerPubkey] in
  /// [environment], and again each time it changes.
  ///
  /// Reads both tables in one SQLite snapshot, so the transition that removes
  /// a completed 1:1 outbox row and marks its local message is seen at once.
  ///
  /// Emits an [UnknownOutgoingWrapStatusException] error when the outbox row
  /// carries a recipient status this build does not know, rather than
  /// guessing a state for it.
  Stream<DmDeliveryState> watchDeliveryState({
    required String ownerPubkey,
    required String rumorId,
    required String? environment,
  }) {
    final query = customSelect(
      '''
      SELECT o.recipient_wrap_status AS status, o.recipient_wrap_event_id AS held,
             o.recipient_wrap_last_error AS error,
             EXISTS (SELECT 1 FROM direct_messages m
                      WHERE m.owner_pubkey = ?1 AND m.id = ?2 AND m.sender_pubkey = ?1
                        AND m.is_deleted = 0 AND m.recipient_accepted_environment = ?3) AS accepted
        FROM (SELECT 1)
        LEFT JOIN outgoing_dms o ON o.owner_pubkey = ?1 AND o.id = ?2
              AND (o.environment IS NULL OR o.environment = ?3)
      ''',
      variables: [
        Variable.withString(ownerPubkey),
        Variable.withString(rumorId),
        Variable.withString(environment ?? ''),
      ],
      readsFrom: {directMessages, attachedDatabase.outgoingDms},
    );
    return query.watchSingle().map((row) {
      final rawStatus = row.readNullable<String>('status');
      final status = rawStatus == null
          ? null
          : parseOutgoingWrapStatus(rawStatus);
      final accepted = row.read<bool>('accepted');
      final held = row.readNullable<String>('held') != null;
      return switch (status) {
        null => accepted ? DmDeliveryState.accepted : DmDeliveryState.cancelled,
        OutgoingWrapStatus.blocked ||
        OutgoingWrapStatus.cancelled ||
        OutgoingWrapStatus.withheld => DmDeliveryState.cancelled,
        OutgoingWrapStatus.sent => DmDeliveryState.accepted,
        OutgoingWrapStatus.pending ||
        OutgoingWrapStatus.failed when accepted => DmDeliveryState.accepted,
        OutgoingWrapStatus.pending ||
        OutgoingWrapStatus.failed when held => DmDeliveryState.held,
        OutgoingWrapStatus.pending => DmDeliveryState.queued,
        // Matches the exact stored text of `outgoingDmOfflineError`: that
        // failure is still queued, waiting for a relay route.
        OutgoingWrapStatus.failed
            when row.readNullable<String>('error') == outgoingDmOfflineError =>
          DmDeliveryState.queued,
        OutgoingWrapStatus.failed => DmDeliveryState.failed,
      };
    }).distinct();
  }

  /// Reads the message, verified alias, and room eligibility in one snapshot.
  /// A legacy ledger row settles the wait but never resolves a target.
  Stream<DmWrapRecord> watchWrapTarget({
    required String ownerPubkey,
    required String giftWrapId,
  }) {
    if (ownerPubkey.isEmpty) {
      throw ArgumentError.value(ownerPubkey, 'ownerPubkey');
    }
    final db = attachedDatabase;
    return customSelect(
          '''
      WITH ledger AS (
        SELECT verified_message_id FROM processed_gift_wraps
        WHERE owner_pubkey = ?1 AND gift_wrap_id = ?2
      ), target AS (
        SELECT id FROM direct_messages WHERE owner_pubkey = ?1 AND gift_wrap_id = ?2
        UNION ALL SELECT verified_message_id FROM ledger
      )
      SELECT EXISTS(SELECT 1 FROM processed_gift_wraps WHERE owner_pubkey IN (?1, '')
                    AND gift_wrap_id = ?2) AS has_ledger,
             EXISTS(SELECT 1 FROM ledger WHERE verified_message_id IS NOT NULL) AS has_alias,
             m.id, m.conversation_id, m.sender_pubkey, m.is_deleted,
             c.participant_pubkeys, c.current_user_has_sent,
             (c.id IS NULL OR c.is_dismissed OR m.id = m.gift_wrap_id OR m.message_kind NOT IN (14, 15)
              OR r.removed_at >= m.created_at OR (c.is_group AND r.removed_at IS NOT NULL
                AND (r.rejoined_at IS NULL OR r.rejoined_at > m.created_at))
              OR EXISTS(SELECT 1 FROM removed_message_ids WHERE owner_pubkey = ?1 AND rumor_id = m.id)
             ) AS hidden
      FROM (SELECT 1)
      LEFT JOIN direct_messages m ON m.owner_pubkey = ?1 AND m.id = (SELECT id FROM target LIMIT 1)
      LEFT JOIN conversations c ON c.owner_pubkey = ?1 AND c.id = m.conversation_id
      LEFT JOIN removed_conversations r ON r.owner_pubkey = ?1 AND r.conversation_id = m.conversation_id
      ''',
          variables: [
            Variable.withString(ownerPubkey),
            Variable.withString(giftWrapId),
          ],
          readsFrom: {
            directMessages,
            db.conversations,
            db.processedGiftWraps,
            db.removedMessageIds,
            db.removedConversations,
          },
        )
        .watchSingle()
        .map(
          (row) => (
            hasLedger: row.read<bool>('has_ledger'),
            hasAlias: row.read<bool>('has_alias'),
            messageId: row.readNullable<String>('id'),
            conversationId: row.readNullable<String>('conversation_id'),
            sender: row.readNullable<String>('sender_pubkey'),
            participantsJson: row.readNullable<String>('participant_pubkeys'),
            isDeleted: row.readNullable<bool>('is_deleted') ?? false,
            isHidden: row.readNullable<bool>('hidden') ?? false,
            hasSent: row.readNullable<bool>('current_user_has_sent') ?? false,
          ),
        )
        .distinct();
  }

  /// Soft-deleted locally; the kind-5 wrap still needs a confirmed delivery.
  static const String deletionPending = 'deletion_pending';

  /// A relay confirmed the wrap for every recipient. Terminal.
  static const String _deletionSent = 'deletion_sent';

  /// Send policy blocked every recipient that failed. Terminal, and NOT a
  /// claim of full delivery — recipients outside the block may already have
  /// received the retraction.
  ///
  /// Public because the repository maps it to the failed-retraction bubble
  /// state (#8201).
  static const String deletionBlocked = 'deletion_blocked';

  /// The automatic retries ran out with no relay confirming the wrap for
  /// every recipient (#10012). Not terminal: the row keeps its kind-5 and
  /// held wraps, stays on the retry worklist for a later launch, and the
  /// sender sees a warning with Try again instead of a spinner.
  static const String deletionUnconfirmed = 'deletion_unconfirmed';

  /// Own retractions whose message the sender still sees in the thread: none
  /// is confirmed for every recipient yet.
  static const List<String> retractionsShownToSender = [
    deletionPending,
    deletionBlocked,
    deletionUnconfirmed,
  ];

  /// Own retractions whose message still previews its conversation: the ones
  /// that did not reach every recipient and wait on the sender's Try again.
  ///
  /// A [deletionPending] one is left out. The conversation screen shows it as
  /// gone already and brings it back only when it ends in one of these, so the
  /// conversation list follows suit.
  static const List<String> retractionsPreviewedToSender = [
    deletionBlocked,
    deletionUnconfirmed,
  ];

  /// Build a filter expression that returns rows owned by [ownerPubkey]
  /// **or** legacy rows with no owner.
  ///
  /// A legacy row is `''` after the v12 migration and `NULL` before it. Both
  /// arms are kept: the delete side (`clearForAccountSwitch`, `clearUnowned`)
  /// has always matched on either, and an older binary writing `NULL` between
  /// an upgrade and the migration must stay readable. Testing only `IS NULL`
  /// would make every backfilled row invisible to its own account (#6645).
  Expression<bool> _visibleToOwner(
    $DirectMessagesTable row,
    String? ownerPubkey,
  ) {
    if (ownerPubkey == null) return const Constant(true);
    final exactOwner = row.ownerPubkey.equals(ownerPubkey);
    final legacy = row.ownerPubkey.equals('') | row.ownerPubkey.isNull();
    final ownedCopy = directMessages.createAlias('owned_direct_message');
    final exactCopyExists = existsQuery(
      selectOnly(ownedCopy)
        ..addColumns([ownedCopy.id])
        ..where(
          ownedCopy.id.equalsExp(row.id) &
              ownedCopy.ownerPubkey.equals(ownerPubkey),
        ),
    );
    return exactOwner | (legacy & exactCopyExists.not());
  }

  /// Rows [ownerPubkey] holds, counting a legacy unowned row as its own.
  ///
  /// Unlike [_visibleToOwner] this ignores the owned-copy shadowing: a
  /// dedup probe asks whether the account has handled the wrap, not which of
  /// two rows it should read.
  Expression<bool> _heldBy($DirectMessagesTable row, String ownerPubkey) {
    return row.ownerPubkey.equals(ownerPubkey) |
        row.ownerPubkey.equals('') |
        row.ownerPubkey.isNull();
  }

  /// Rows the sender must still be able to recognize in the conversation.
  ///
  /// An own retraction in [retractionsShownToSender] is deliberately kept
  /// even though `is_deleted` is already true, until every recipient confirms
  /// the deletion. The conversation screen collapses a pending one and shows
  /// it again only if the retraction fails, so the row has to stay until then.
  ///
  /// Never NULL, so [isRetracted] can negate it: a status that is NULL makes
  /// `IN` NULL, and NOT NULL is NULL too.
  Expression<bool> _visibleInThread(
    $DirectMessagesTable t,
    String? ownerPubkey,
  ) => _keptForSender(t, ownerPubkey, retractionsShownToSender);

  /// Rows that may preview the conversation: as [_visibleInThread], without
  /// the sender's own pending retraction ([retractionsPreviewedToSender]).
  Expression<bool> _previewedInConversation(
    $DirectMessagesTable t,
    String? ownerPubkey,
  ) => _keptForSender(t, ownerPubkey, retractionsPreviewedToSender);

  /// Rows not deleted, or [ownerPubkey]'s own retraction in one of
  /// [retractions]. Never NULL.
  Expression<bool> _keptForSender(
    $DirectMessagesTable t,
    String? ownerPubkey,
    List<String> retractions,
  ) {
    final uncertainOwnRetraction = ownerPubkey == null
        ? const Constant(false)
        : t.senderPubkey.equals(ownerPubkey) &
              t.deletionPublishStatus.isNotNull() &
              t.deletionPublishStatus.isIn(retractions);
    return t.isDeleted.equals(false) | uncertainOwnRetraction;
  }

  /// Insert a decrypted DM, returning whether a row was actually written.
  ///
  /// Uses `INSERT OR IGNORE` so that violations on either the primary key
  /// (`id`, `owner_pubkey`) **or** the UNIQUE index on (`gift_wrap_id`,
  /// `owner_pubkey`) are handled gracefully without throwing. A `false` return
  /// means a local uniqueness constraint skipped the row, and callers must
  /// avoid advancing receive-side state that depends on a newly persisted
  /// message.
  ///
  /// NIP-17 rumor events are immutable — the same rumor ID always carries
  /// the same content. Both the rumor ID and the gift-wrap ID are unique per
  /// owner: an outgoing row holds the recipient's wrap ID and a kind-4 ID is
  /// shared by both ends, so two local accounts can hold one ID (#6645).
  ///
  /// For kind 14 (text), only [content] is used.
  /// For kind 15 (file), [content] holds the file URL and file metadata
  /// fields are populated from the event tags.
  Future<bool> insertMessage({
    required String id,
    required String conversationId,
    required String senderPubkey,
    required String content,
    required int createdAt,
    required String giftWrapId,
    int messageKind = 14,
    String? replyToId,
    String? subject,
    String? tagsJson,
    String? fileType,
    String? encryptionAlgorithm,
    String? decryptionKey,
    String? decryptionNonce,
    String? fileHash,
    String? originalFileHash,
    int? fileSize,
    String? dimensions,
    String? blurhash,
    String? thumbnailUrl,
    String? ownerPubkey,
    String? sendBatchId,
  }) async {
    final inserted = await into(directMessages).insertReturningOrNull(
      DirectMessagesCompanion.insert(
        id: id,
        conversationId: conversationId,
        senderPubkey: senderPubkey,
        content: content,
        createdAt: createdAt,
        giftWrapId: giftWrapId,
        messageKind: Value(messageKind),
        replyToId: Value(replyToId),
        subject: Value(subject),
        tagsJson: Value(tagsJson),
        fileType: Value(fileType),
        encryptionAlgorithm: Value(encryptionAlgorithm),
        decryptionKey: Value(decryptionKey),
        decryptionNonce: Value(decryptionNonce),
        fileHash: Value(fileHash),
        originalFileHash: Value(originalFileHash),
        fileSize: Value(fileSize),
        dimensions: Value(dimensions),
        blurhash: Value(blurhash),
        thumbnailUrl: Value(thumbnailUrl),
        // A caller with no owner is writing an unattributed row; `''` is
        // this schema's legacy sentinel and is what the composite key
        // needs, since a NULL cannot participate in it (#6645).
        ownerPubkey: Value(ownerPubkey ?? ''),
        sendBatchId: Value(sendBatchId),
      ),
      mode: InsertMode.insertOrIgnore,
    );
    return inserted != null;
  }

  /// Every row in a conversation, **including** soft-deleted ones, oldest
  /// first.
  ///
  /// [getMessagesForConversation] filters `is_deleted`, which is right for
  /// rendering and wrong for repair: the group-conversation recovery pass
  /// (#8407) reconstructs a destroyed room's membership from the stored
  /// rumor `p` tags, and a room whose surviving rows happen to be soft-deleted
  /// would otherwise look like an ordinary 1:1.
  ///
  /// Oldest first so a caller walking a reply chain sees a parent before its
  /// children.
  Future<List<DirectMessageRow>> getAllMessagesForConversationIncludingDeleted(
    String conversationId, {
    required String ownerPubkey,
  }) {
    return (select(directMessages)
          ..where(
            (t) =>
                t.conversationId.equals(conversationId) &
                _visibleToOwner(t, ownerPubkey),
          )
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
  }

  /// Re-point an explicit set of messages at [toConversationId].
  ///
  /// Deliberately keyed on message ids rather than a source conversation.
  /// #8401 deleted a `reassignConversation({fromConversationId, ...})` whose
  /// whole-conversation shape is what let a startup pass fold a group into a
  /// 1:1 and erase its other participants; taking ids makes that bulk merge
  /// unexpressible here.
  ///
  /// Returns the number of rows moved.
  Future<int> reassignMessages({
    required List<String> messageIds,
    required String toConversationId,
    required String ownerPubkey,
  }) {
    if (messageIds.isEmpty) return Future.value(0);
    return (update(directMessages)..where(
          (t) => t.id.isIn(messageIds) & _visibleToOwner(t, ownerPubkey),
        ))
        .write(
          DirectMessagesCompanion(conversationId: Value(toConversationId)),
        );
  }

  /// Replies stored in a group that answer a message [ownerPubkey] does not
  /// hold: the missing message's id, mapped to the groups holding such a
  /// reply.
  ///
  /// A reply stored before the message it answers cannot yet be told from the
  /// first message of a room, and `reply_to_id` has no index to find it by
  /// when that message arrives. A caller reads this once and keeps it.
  ///
  /// Groups the account has written in are left out: the caller only wants
  /// rooms it may still take apart.
  Future<Map<String, Set<String>>> groupRepliesMissingTheirTarget({
    required String ownerPubkey,
  }) async {
    final rows = await customSelect(
      '''
      SELECT m.reply_to_id AS target_id, m.conversation_id AS conversation_id
      FROM direct_messages m
      INNER JOIN conversations c
        ON c.id = m.conversation_id AND c.owner_pubkey = m.owner_pubkey
      WHERE m.owner_pubkey = ?1
        AND c.is_group = 1
        AND c.current_user_has_sent = 0
        AND m.reply_to_id IS NOT NULL
        AND NOT EXISTS (
          SELECT 1 FROM direct_messages target
          WHERE target.id = m.reply_to_id AND target.owner_pubkey = ?1
        )
      ''',
      variables: [Variable.withString(ownerPubkey)],
    ).get();
    final groupsByTarget = <String, Set<String>>{};
    for (final row in rows) {
      groupsByTarget
          .putIfAbsent(row.read<String>('target_id'), () => <String>{})
          .add(row.read<String>('conversation_id'));
    }
    return groupsByTarget;
  }

  /// Get messages for a conversation, newest first.
  ///
  /// Excludes confirmed soft-deleted messages while retaining own messages
  /// whose delete-for-everyone delivery is still pending or failed.
  Future<List<DirectMessageRow>> getMessagesForConversation(
    String conversationId, {
    int? limit,
    int? offset,
    String? ownerPubkey,
  }) {
    final query = select(directMessages)
      ..where(
        (t) =>
            t.conversationId.equals(conversationId) &
            _visibleInThread(t, ownerPubkey) &
            _visibleToOwner(t, ownerPubkey),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
        // `id` is the rumor event hash: this secondary sort is a stable but
        // arbitrary tie-break for messages sharing a `createdAt` second. Keep
        // it `id DESC` to match ConversationsDao.backfillLatestMessagePreviews
        // so the inbox preview agrees with the open conversation's newest row.
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ]);
    if (limit != null) query.limit(limit, offset: offset);
    return query.get();
  }

  /// The message that previews [conversationId] in the conversation list:
  /// the newest one [getMessagesForConversation] returns, other than the
  /// sender's own pending retraction ([retractionsPreviewedToSender]). Null
  /// when there is none.
  Future<DirectMessageRow?> latestPreviewedMessage(
    String conversationId, {
    String? ownerPubkey,
  }) {
    return (select(directMessages)
          ..where(
            (t) =>
                t.conversationId.equals(conversationId) &
                _previewedInConversation(t, ownerPubkey) &
                _visibleToOwner(t, ownerPubkey),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Watch messages for a conversation (reactive stream), newest first.
  ///
  /// Excludes confirmed soft-deleted messages while retaining own messages
  /// whose delete-for-everyone delivery is still pending or failed.
  Stream<List<DirectMessageRow>> watchMessagesForConversation(
    String conversationId, {
    int? limit,
    String? ownerPubkey,
  }) {
    final query = select(directMessages)
      ..where(
        (t) =>
            t.conversationId.equals(conversationId) &
            _visibleInThread(t, ownerPubkey) &
            _visibleToOwner(t, ownerPubkey),
      )
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
        // `id` is the rumor event hash: this secondary sort is a stable but
        // arbitrary tie-break for messages sharing a `createdAt` second. Keep
        // it `id DESC` to match ConversationsDao.backfillLatestMessagePreviews
        // so the inbox preview agrees with the open conversation's newest row.
        (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
      ]);
    if (limit != null) query.limit(limit);
    return query.watch();
  }

  /// One-to-one application history; callers validate complete metadata tags.
  Stream<List<DirectMessageRow>> watchApplicationMessages({
    required String ownerPubkey,
    required String marker,
  }) {
    if (ownerPubkey.isEmpty) return Stream.value(const []);
    final rooms = attachedDatabase.conversations;
    return (select(directMessages)
          ..where(
            (t) =>
                _visibleToOwner(t, ownerPubkey) &
                t.isDeleted.equals(false) &
                t.tagsJson.contains('"$marker"') &
                existsQuery(
                  selectOnly(rooms)
                    ..addColumns([rooms.id])
                    ..where(
                      rooms.id.equalsExp(t.conversationId) &
                          rooms.isGroup.equals(true) &
                          (rooms.ownerPubkey.equals(ownerPubkey) |
                              rooms.ownerPubkey.equals('') |
                              rooms.ownerPubkey.isNull()),
                    ),
                ).not(),
          )
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  /// Soft-delete a message by rumor event ID (NIP-09 kind 5).
  ///
  /// Sets `is_deleted = true` instead of removing the row so the
  /// `gift_wrap_id` remains for deduplication.
  ///
  /// Returns `true` if the row was updated, `false` if [rumorId] was not
  /// found.
  Future<bool> markMessageDeleted(String rumorId, {String? ownerPubkey}) async {
    final rows =
        await (update(directMessages)..where(
              (t) => t.id.equals(rumorId) & _visibleToOwner(t, ownerPubkey),
            ))
            .write(const DirectMessagesCompanion(isDeleted: Value(true)));
    return rows > 0;
  }

  /// Soft-delete [rumorId] and durably record the kind-5 rumor that still
  /// has to reach the recipient.
  ///
  /// One write, so a crash between recording the user's intent and storing
  /// the rumor cannot lose the retraction. The sender's conversation query
  /// keeps the row, which the conversation screen collapses, while
  /// `deletion_publish_status = 'deletion_pending'` keeps it on the retry
  /// worklist until every recipient confirms the wrap. Mirrors
  /// `DmReactionsDao.markOwnDeletionPending`.
  ///
  /// The wraps held for an earlier kind-5 (#10012) are kept only when
  /// [deletionRumorJson] is that same kind-5, as when a blocked retraction is
  /// tried again.
  ///
  /// Returns `true` if the row was updated, `false` if [rumorId] was not
  /// found.
  Future<bool> markMessageDeletionPending(
    String rumorId, {
    required String deletionRumorJson,
    String? ownerPubkey,
  }) {
    return transaction(() async {
      final row = await _firstVisible(rumorId, ownerPubkey);
      final sameRetraction = row?.deletionRumorJson == deletionRumorJson;
      final rows =
          await (update(directMessages)..where(
                (t) => t.id.equals(rumorId) & _visibleToOwner(t, ownerPubkey),
              ))
              .write(
                DirectMessagesCompanion(
                  isDeleted: const Value(true),
                  deletionRumorJson: Value(deletionRumorJson),
                  deletionPublishStatus: const Value(deletionPending),
                  heldDeletionWraps: sameRetraction
                      ? const Value.absent()
                      : const Value(null),
                ),
              );
      return rows > 0;
    });
  }

  /// Record that a fallback-pool relay accepted [wrapEventId], a gift wrap of
  /// the kind-5 retracting [rumorId], for [recipientPubkey] while their inbox
  /// could not be read (#10012), in [DirectMessages.heldDeletionWraps].
  ///
  /// Recorded only while the retraction is still pending, or unconfirmed
  /// because its retries ran out (an automatic retry leaves it so), with its
  /// stored kind-5, so an attempt that ends after another one settled the row
  /// records nothing. A recipient already recorded as having the retraction
  /// keeps that. Returns whether it was recorded.
  Future<bool> recordHeldDeletionWrap(
    String rumorId, {
    required String recipientPubkey,
    required String wrapEventId,
    String? ownerPubkey,
  }) => _recordDeletionWraps(
    rumorId,
    wraps: {recipientPubkey: wrapEventId},
    delivered: false,
    ownerPubkey: ownerPubkey,
  );

  /// Record that each recipient in [wraps] has the retraction of [rumorId],
  /// through the gift wrap it names, in [DirectMessages.heldDeletionWraps]
  /// (#10012), so a later attempt sends them nothing. Recorded on the terms
  /// [recordHeldDeletionWrap] records on. Returns whether it was recorded.
  Future<bool> recordDeliveredDeletionWraps(
    String rumorId, {
    required Map<String, String> wraps,
    String? ownerPubkey,
  }) => _recordDeletionWraps(
    rumorId,
    wraps: wraps,
    delivered: true,
    ownerPubkey: ownerPubkey,
  );

  Future<bool> _recordDeletionWraps(
    String rumorId, {
    required Map<String, String> wraps,
    required bool delivered,
    String? ownerPubkey,
  }) {
    return transaction(() async {
      final row = await _firstVisible(rumorId, ownerPubkey);
      if (row == null ||
          row.deletionRumorJson == null ||
          (row.deletionPublishStatus != deletionPending &&
              row.deletionPublishStatus != deletionUnconfirmed)) {
        return false;
      }
      final rows =
          await (update(directMessages)..where(
                (t) => t.id.equals(rumorId) & _visibleToOwner(t, ownerPubkey),
              ))
              .write(
                DirectMessagesCompanion(
                  heldDeletionWraps: Value(
                    withHeldWraps(
                      row.heldDeletionWraps,
                      wraps,
                      delivered: delivered,
                    ),
                  ),
                ),
              );
      return rows > 0;
    });
  }

  /// A relay confirmed the deletion wrap: drop the stored rumor and move the
  /// row to the terminal `'deletion_sent'` status so the sweep stops.
  Future<bool> markMessageDeletionSent(String rumorId, {String? ownerPubkey}) =>
      _settleMessageDeletion(
        rumorId,
        status: _deletionSent,
        // Delivered, so there is nothing left to replay.
        retainRumor: false,
        // Delivered: keep the row retracted.
        restoreToThread: false,
        ownerPubkey: ownerPubkey,
      );

  /// Send policy blocked every failed recipient: stop re-driving a send that
  /// will always be refused, but record it as `'deletion_blocked'` rather than
  /// `'deletion_sent'`. Other recipients may already have succeeded.
  ///
  /// The reaction path collapses these two, reasoning that a blocked peer
  /// never received the reaction either so the removal is moot. That does not
  /// transfer to a message, which may well have been delivered before the
  /// block took effect — calling it sent would misreport a message the peer
  /// still holds.
  ///
  /// The rumor is **kept** (#8226). It is the retraction's event identity: a
  /// replay would keep every attempt one kind-5, where rebuilding mints a
  /// fresh id per attempt. The warning affordance can move the row back to
  /// pending and replay this exact payload.
  ///
  /// [restoreToThread] keeps the original bubble recognizable while its
  /// failed status explains that deletion was not confirmed for everyone.
  ///
  /// "Blocked" is not always a send-policy verdict: the marker it derives from
  /// is a substring match with several Keycast sources, so #7337's
  /// scope-denied signer 403 lands here too.
  Future<bool> markMessageDeletionBlocked(
    String rumorId, {
    required bool restoreToThread,
    String? ownerPubkey,
  }) => _settleMessageDeletion(
    rumorId,
    status: deletionBlocked,
    retainRumor: true,
    restoreToThread: restoreToThread,
    ownerPubkey: ownerPubkey,
  );

  /// Record that the automatic retries of the pending retraction of [rumorId]
  /// ran out without every recipient confirming it (#10012).
  ///
  /// The row keeps its kind-5, its held wraps and `is_deleted`, so the sender
  /// sees it with a warning and Try again, and a later launch retries it.
  /// Only a `deletion_pending` row changes, so a confirmation or a block that
  /// landed first is never overwritten. Returns whether the row was changed.
  Future<bool> markMessageDeletionUnconfirmed(
    String rumorId, {
    String? ownerPubkey,
  }) async {
    final rows =
        await (update(directMessages)..where(
              (t) =>
                  t.id.equals(rumorId) &
                  _visibleToOwner(t, ownerPubkey) &
                  t.deletionPublishStatus.equals(deletionPending),
            ))
            .write(
              const DirectMessagesCompanion(
                deletionPublishStatus: Value(deletionUnconfirmed),
              ),
            );
    return rows > 0;
  }

  /// Move a retraction whose retries ran out ([deletionUnconfirmed]) back to
  /// pending for the sender's Try again (#10012), keeping its kind-5 and held
  /// wraps. Compare-and-set: only an unconfirmed row changes, so one that
  /// settled as sent or blocked in the meantime is never reopened. Returns
  /// whether the row was changed.
  Future<bool> markUnconfirmedMessageDeletionPending(
    String rumorId, {
    String? ownerPubkey,
  }) async {
    final rows =
        await (update(directMessages)..where(
              (t) =>
                  t.id.equals(rumorId) &
                  _visibleToOwner(t, ownerPubkey) &
                  t.deletionPublishStatus.equals(deletionUnconfirmed),
            ))
            .write(
              const DirectMessagesCompanion(
                deletionPublishStatus: Value(deletionPending),
              ),
            );
    return rows > 0;
  }

  /// Move a deletion row to a terminal [status].
  ///
  /// [retainRumor] and [restoreToThread] are required rather than defaulted:
  /// whether the payload survives, and whether the message comes back, are the
  /// whole difference between the two terminal states, so a future third
  /// caller has to decide both deliberately. The wraps held for the rumor
  /// (#10012) go or stay with it.
  ///
  /// `is_deleted` is written in both directions rather than left absent: a
  /// restored blocked row is visible AND still holds a rumor, so a later
  /// confirmed retraction of it reaching [markMessageDeletionSent] has to hide
  /// it again rather than leave it on screen.
  Future<bool> _settleMessageDeletion(
    String rumorId, {
    required String status,
    required bool retainRumor,
    required bool restoreToThread,
    String? ownerPubkey,
  }) async {
    final rows =
        await (update(directMessages)..where(
              (t) => t.id.equals(rumorId) & _visibleToOwner(t, ownerPubkey),
            ))
            .write(
              DirectMessagesCompanion(
                deletionRumorJson: retainRumor
                    ? const Value.absent()
                    : const Value(null),
                heldDeletionWraps: retainRumor
                    ? const Value.absent()
                    : const Value(null),
                isDeleted: Value(!restoreToThread),
                deletionPublishStatus: Value(status),
              ),
            );
    return rows > 0;
  }

  /// Own deletions still awaiting confirmed delivery, oldest first — the
  /// retry sweep's worklist. A row whose earlier automatic retries ran out
  /// ([deletionUnconfirmed]) stays on it, so a later launch tries again.
  ///
  /// Scoped to rows this account authored *and* soft-deleted, so a peer's
  /// deletion applied locally is never re-published from this device.
  Future<List<DirectMessageRow>> getRetryableOwnMessageDeletions({
    required String ownerPubkey,
  }) {
    return (select(directMessages)
          ..where(
            (t) =>
                _visibleToOwner(t, ownerPubkey) &
                t.senderPubkey.equals(ownerPubkey) &
                t.isDeleted.equals(true) &
                t.deletionRumorJson.isNotNull() &
                t.deletionPublishStatus.isIn(const [
                  deletionPending,
                  deletionUnconfirmed,
                ]),
          )
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
  }

  /// The row an update of [rumorId] for [ownerPubkey] reads first. Unlike
  /// [getMessageById] it never throws when, with no owner given, several
  /// accounts hold the id.
  Future<DirectMessageRow?> _firstVisible(String rumorId, String? ownerPubkey) {
    return (select(directMessages)
          ..where((t) => t.id.equals(rumorId) & _visibleToOwner(t, ownerPubkey))
          ..limit(1))
        .getSingleOrNull();
  }

  /// Look up a message by rumor event ID.
  ///
  /// Used to validate sender pubkey before applying a kind 5 deletion.
  Future<DirectMessageRow?> getMessageById(String id, {String? ownerPubkey}) {
    return (select(directMessages)..where(
          (t) => t.id.equals(id) & _visibleToOwner(t, ownerPubkey),
        ))
        .getSingleOrNull();
  }

  /// Whether [rumorId] is retracted for [ownerPubkey]: its row stays, for
  /// deduplication, but the thread no longer shows it. Your own retraction
  /// counts only once delivered, as the thread shows the message until then.
  /// False when there is no row.
  Future<bool> isRetracted(
    String rumorId, {
    required String ownerPubkey,
  }) async {
    final query = selectOnly(directMessages)
      ..addColumns([directMessages.id])
      ..where(
        directMessages.id.equals(rumorId) &
            _visibleToOwner(directMessages, ownerPubkey) &
            _visibleInThread(directMessages, ownerPubkey).not(),
      )
      ..limit(1);
    return await query.getSingleOrNull() != null;
  }

  /// Has [ownerPubkey] already persisted a message for [giftWrapId] (dedup)?
  ///
  /// Owner-scoped: a wrap id is unique to one account only for an inbound
  /// NIP-17 wrap. An outgoing row stores the *recipient's* wrap id, and a
  /// kind-4 id is shared by sender and recipient, so on a device holding both
  /// ends one id sits on two accounts' rows (#6645). A legacy unowned row
  /// counts as the account's own, as in every other owner-scoped read.
  Future<bool> hasGiftWrap(
    String giftWrapId, {
    required String ownerPubkey,
  }) async {
    final query = selectOnly(directMessages)
      ..where(
        directMessages.giftWrapId.equals(giftWrapId) &
            _heldBy(directMessages, ownerPubkey),
      )
      ..addColumns([directMessages.id])
      ..limit(1);
    return (await query.get()).isNotEmpty;
  }

  /// Which of [giftWrapIds] [ownerPubkey] already has a persisted message row
  /// for. Batched counterpart to [hasGiftWrap]: one `IN` query instead of N
  /// single-id lookups, used by the history-drain dedup probe to avoid a
  /// per-wrap DB round trip. Returns an empty set for an empty input.
  Future<Set<String>> giftWrapIdsPresent(
    Set<String> giftWrapIds, {
    required String ownerPubkey,
  }) async {
    if (giftWrapIds.isEmpty) return const <String>{};
    final query = selectOnly(directMessages)
      ..addColumns([directMessages.giftWrapId])
      ..where(
        directMessages.giftWrapId.isIn(giftWrapIds) &
            _heldBy(directMessages, ownerPubkey),
      );
    final rows = await query.get();
    final present = <String>{};
    for (final row in rows) {
      final id = row.read(directMessages.giftWrapId);
      if (id != null) present.add(id);
    }
    return present;
  }

  /// Restricts a dedup match to rows that arrived over [counterpart]'s
  /// protocol, read off the two id columns.
  ///
  /// The NIP-04 receive path stores the wire event id in BOTH `id` and
  /// `gift_wrap_id`; every NIP-17 path stores a rumor id distinct from its
  /// gift-wrap id. Both columns are `NOT NULL`, so `id = gift_wrap_id` is a
  /// plain two-valued predicate and its negation is exact.
  Expression<bool> _arrivedOverCounterpart(DmDedupCounterpart counterpart) {
    final arrivedOverNip04 = directMessages.id.equalsExp(
      directMessages.giftWrapId,
    );
    return switch (counterpart) {
      DmDedupCounterpart.nip04Copy => arrivedOverNip04,
      DmDedupCounterpart.nip17Copy => arrivedOverNip04.not(),
      DmDedupCounterpart.unconstrained => const Constant(true),
    };
  }

  /// Whether a message with the same sender and content is already stored in
  /// [conversationId] within ±[windowSeconds] **and** arrived over the
  /// protocol named by [counterpart].
  ///
  /// This answers the SELF-AUTHORED question — "have I already persisted this
  /// send?" — with existence semantics, which is what those callers need: a
  /// group send's siblings all match the one local row the fan-out wrote, and
  /// every one of them must be suppressed. Prefer [hasMessageWithSendBatchId]
  /// when the batch token is available, since it matches exactly instead of
  /// heuristically. Self-authored callers pass
  /// [DmDedupCounterpart.unconstrained], because the row may carry either
  /// arrival shape: every NIP-17 send path before #2654 wrote the gift-wrap id
  /// into both columns, so a row from that window reads as NIP-04 (#8211).
  ///
  /// For the CROSS-PROTOCOL twin — a dual-send that put one message on the
  /// wire twice, as a NIP-17 rumor and a NIP-04 event with unrelated ids —
  /// use [claimCrossProtocolTwin] instead. Existence is the wrong question
  /// there: a twin is 1:1, and asking existence let one stored copy swallow
  /// every same-text arrival in the window (#8211). Same-protocol replays need
  /// no help from either method — the primary key on (`id`, `owner_pubkey`)
  /// and the UNIQUE index on `gift_wrap_id` already make [insertMessage] a
  /// no-op for them.
  Future<bool> hasMatchingMessage({
    required String conversationId,
    required String senderPubkey,
    required String content,
    required int createdAt,
    required DmDedupCounterpart counterpart,
    int windowSeconds = 5,
    String? ownerPubkey,
  }) async {
    final query = selectOnly(directMessages)
      ..where(
        _dedupWindow(
          conversationId: conversationId,
          senderPubkey: senderPubkey,
          content: content,
          createdAt: createdAt,
          counterpart: counterpart,
          windowSeconds: windowSeconds,
          ownerPubkey: ownerPubkey,
        ),
      )
      ..addColumns([directMessages.id])
      ..limit(1);
    final result = await query.getSingleOrNull();
    return result != null;
  }

  /// The `(sender, content, ~time)` dedup window, shared by
  /// [hasMatchingMessage] and [claimCrossProtocolTwin] so the arrival-shape
  /// rule has exactly one definition.
  Expression<bool> _dedupWindow({
    required String conversationId,
    required String senderPubkey,
    required String content,
    required int createdAt,
    required DmDedupCounterpart counterpart,
    required int windowSeconds,
    required String? ownerPubkey,
  }) {
    return directMessages.conversationId.equals(conversationId) &
        directMessages.senderPubkey.equals(senderPubkey) &
        directMessages.content.equals(content) &
        directMessages.createdAt.isBiggerOrEqualValue(
          createdAt - windowSeconds,
        ) &
        directMessages.createdAt.isSmallerOrEqualValue(
          createdAt + windowSeconds,
        ) &
        _arrivedOverCounterpart(counterpart) &
        _visibleToOwner(directMessages, ownerPubkey);
  }

  /// Claims the cross-protocol twin of an arriving message, marking it so no
  /// later arrival can claim it again. Returns true when one was claimed,
  /// meaning the caller must drop the arriving event as a duplicate.
  ///
  /// This is the dual-send question, and it is deliberately NOT
  /// [hasMatchingMessage]. That method asks whether a matching row *exists* —
  /// correct for a self-authored send, which any number of echoes may
  /// legitimately match. A twin is 1:1: one message put on the wire twice
  /// yields exactly one counterpart, so a stored copy may absorb exactly one.
  /// Asking existence let a single stored NIP-04 row swallow every same-text
  /// NIP-17 arrival inside the window — #7324's own symptom, surviving in the
  /// NIP-04-first ordering (#8211). Measured on device before this fix: three
  /// messages sent, one bubble shown.
  ///
  /// The claim is ONE statement on purpose — an `UPDATE ... WHERE id IN
  /// (SELECT ... LIMIT 1)`. A drift transaction does not serialize the
  /// statements issued inside it, so a select-then-update pair can interleave
  /// with a concurrent claim and hand the same row to both arrivals. Here the
  /// affected row count comes back from the same write, with no await point in
  /// between.
  ///
  /// [counterpart] names the protocol the twin must have arrived over.
  /// [DmDedupCounterpart.unconstrained] cannot identify a twin and is a caller
  /// error.
  Future<bool> claimCrossProtocolTwin({
    required String conversationId,
    required String senderPubkey,
    required String content,
    required int createdAt,
    required DmDedupCounterpart counterpart,
    int windowSeconds = 5,
    String? ownerPubkey,
  }) async {
    if (counterpart == DmDedupCounterpart.unconstrained) {
      throw ArgumentError.value(
        counterpart,
        'counterpart',
        'A twin must name the protocol it arrived over',
      );
    }

    final unclaimed = selectOnly(directMessages)
      ..addColumns([directMessages.id])
      ..where(
        _dedupWindow(
              conversationId: conversationId,
              senderPubkey: senderPubkey,
              content: content,
              createdAt: createdAt,
              counterpart: counterpart,
              windowSeconds: windowSeconds,
              ownerPubkey: ownerPubkey,
            ) &
            directMessages.twinCollapsed.equals(false),
      )
      ..orderBy([OrderingTerm(expression: directMessages.createdAt)])
      ..limit(1);

    final claimed =
        await (update(directMessages)..where(
              (t) =>
                  t.id.isInQuery(unclaimed) &
                  t.ownerPubkey.equals(ownerPubkey ?? ''),
            ))
            .write(const DirectMessagesCompanion(twinCollapsed: Value(true)));
    return claimed > 0;
  }

  /// Whether a message tagged with group-send [batchId] is already persisted
  /// for [ownerPubkey]. The collision-proof replacement for
  /// [hasMatchingMessage] on the group-send / recovery dedup path: a group
  /// send persists ONE local message for the whole fan-out, stamped with the
  /// batch's durable id (`DirectMessages.sendBatchId`). Recovery of a later
  /// sibling — or the happy-path persist racing a concurrent recovery — asks
  /// this to avoid inserting a second copy.
  ///
  /// Scoped by strict `owner_pubkey` equality (not legacy fallback): generated
  /// send ids are only stamped on the owner's sends, including self-wrap echoes
  /// received on another device, so the NULL-owner legacy branch would only
  /// widen the match with nothing to gain.
  Future<bool> hasMessageWithSendBatchId({
    required String batchId,
    required String ownerPubkey,
  }) async {
    final query = selectOnly(directMessages)
      ..where(
        directMessages.sendBatchId.equals(batchId) &
            directMessages.ownerPubkey.equals(ownerPubkey),
      )
      ..addColumns([directMessages.id])
      ..limit(1);
    final result = await query.getSingleOrNull();
    return result != null;
  }

  /// The subject of [conversationId]'s newest message that carries one, for
  /// [ownerPubkey], trimmed, or null when no message does.
  ///
  /// NIP-17: the newest `subject` in a room is the room's name. Messages
  /// arrive out of order, so the newest by `created_at` decides, not the one
  /// stored last. A name is eligible while its message is visible in the
  /// thread, including during the sender's unconfirmed retraction. Legacy
  /// whitespace-only subjects do not count. Ties on `created_at` go to the
  /// larger id.
  Future<String?> newestSubject({
    required String conversationId,
    required String ownerPubkey,
  }) async {
    final query = selectOnly(directMessages)
      ..where(
        directMessages.conversationId.equals(conversationId) &
            directMessages.ownerPubkey.equals(ownerPubkey) &
            _visibleInThread(directMessages, ownerPubkey) &
            // SQLite's one-argument TRIM strips spaces only.
            FunctionCallExpression<String>('TRIM', [
              directMessages.subject,
              const Variable(_subjectWhitespace),
            ]).equals('').not(),
      )
      ..addColumns([directMessages.subject])
      ..orderBy([
        OrderingTerm.desc(directMessages.createdAt),
        OrderingTerm.desc(directMessages.id),
      ])
      ..limit(1);
    final result = await query.getSingleOrNull();
    final subject = result?.read(directMessages.subject)?.trim();
    return subject == null || subject.isEmpty ? null : subject;
  }

  /// Watches the newest message [senderPubkey] sent in [conversationId] for
  /// [ownerPubkey], among rows whose inner kind is in [kinds]. Emits null when
  /// there is none.
  ///
  /// Rows the sender later deleted count: a deletion takes back the content,
  /// not what the sender chose when they wrote it, and the row keeps its tags.
  ///
  /// Ordered like [newestSubject]: newest `created_at` first, a tie going to
  /// the larger id.
  Stream<DirectMessageRow?> watchNewestMessageFromSender({
    required String conversationId,
    required String senderPubkey,
    required String ownerPubkey,
    required Set<int> kinds,
  }) {
    return (select(directMessages)
          ..where(
            (t) =>
                t.conversationId.equals(conversationId) &
                t.senderPubkey.equals(senderPubkey) &
                t.messageKind.isIn(kinds) &
                _visibleToOwner(t, ownerPubkey),
          )
          ..orderBy([
            (t) => OrderingTerm.desc(t.createdAt),
            (t) => OrderingTerm.desc(t.id),
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  /// The characters [String.trim] removes, so [newestSubject] skips every
  /// subject it would otherwise return empty.
  static const _subjectWhitespace =
      '\t\n\v\f\r\u0085\u00a0\u1680\u2000\u2001\u2002\u2003\u2004\u2005 '
      '\u2006\u2007\u2008\u2009\u200a\u2028\u2029\u202f\u205f\u3000\ufeff';

  /// Ids of every message, deleted ones included, that
  /// [deleteConversationMessages] would remove from [conversationIds] for
  /// [ownerPubkey].
  ///
  /// Shares the delete's owner predicate, so an id captured here is exactly an
  /// id that removal then deletes.
  Future<List<String>> messageIdsForConversations(
    Iterable<String> conversationIds, {
    required String ownerPubkey,
  }) async {
    final ids = conversationIds.toList(growable: false);
    if (ids.isEmpty) return const [];
    final query = selectOnly(directMessages)
      ..addColumns([directMessages.id])
      ..where(
        directMessages.conversationId.isIn(ids) &
            _visibleToOwner(directMessages, ownerPubkey),
      );
    final rows = await query.get();
    return [for (final row in rows) row.read(directMessages.id)!];
  }

  /// Delete all messages in a conversation.
  ///
  /// Returns the number of deleted rows.
  Future<int> deleteConversationMessages(
    String conversationId, {
    String? ownerPubkey,
  }) {
    return (delete(directMessages)..where(
          (t) =>
              t.conversationId.equals(conversationId) &
              _visibleToOwner(t, ownerPubkey),
        ))
        .go();
  }

  /// Delete a single message by ID.
  Future<int> deleteMessage(String id, {String? ownerPubkey}) {
    return (delete(directMessages)..where(
          (t) => t.id.equals(id) & _visibleToOwner(t, ownerPubkey),
        ))
        .go();
  }

  /// Delete messages for multiple conversations in a single batch.
  Future<int> deleteMultipleConversationMessages(
    List<String> conversationIds, {
    String? ownerPubkey,
  }) {
    if (conversationIds.isEmpty) return Future.value(0);
    return (delete(directMessages)..where(
          (t) =>
              t.conversationId.isIn(conversationIds) &
              _visibleToOwner(t, ownerPubkey),
        ))
        .go();
  }

  /// Count messages in a conversation.
  Future<int> countMessages(
    String conversationId, {
    String? ownerPubkey,
  }) async {
    final query = selectOnly(directMessages)
      ..where(
        directMessages.conversationId.equals(conversationId) &
            _visibleToOwner(directMessages, ownerPubkey),
      )
      ..addColumns([directMessages.id.count()]);
    final result = await query.getSingle();
    return result.read(directMessages.id.count()) ?? 0;
  }

  /// Deletes DMs for the departing account plus unattributed legacy rows.
  ///
  /// Ambiguous rows must never cross an account boundary and become visible to
  /// the incoming account. Rows owned by every other known account survive.
  ///
  /// [keepQueuedRetractions] keeps the departing account's own retractions in
  /// [retractionsShownToSender]: the row is the only copy of a kind-5 the
  /// account still has to send when it comes back (#9772). A plain switch sets
  /// it; removing the account from the device does not.
  Future<int> clearForAccountSwitch(
    String ownerPubkey, {
    bool keepQueuedRetractions = false,
  }) {
    return (delete(directMessages)..where(
          (t) =>
              (t.ownerPubkey.equals(ownerPubkey) &
                  _cleanupMayDelete(t, ownerPubkey, keepQueuedRetractions)) |
              t.ownerPubkey.isNull() |
              t.ownerPubkey.equals(''),
        ))
        .go();
  }

  /// Deletes only messages owned by [ownerPubkey], keeping its own queued
  /// retractions when [keepQueuedRetractions] is set, as
  /// [clearForAccountSwitch] does.
  Future<int> deleteAllForOwner(
    String ownerPubkey, {
    bool keepQueuedRetractions = false,
  }) {
    return (delete(directMessages)..where(
          (t) =>
              t.ownerPubkey.equals(ownerPubkey) &
              _cleanupMayDelete(t, ownerPubkey, keepQueuedRetractions),
        ))
        .go();
  }

  /// Deletes every message owned by an account outside [keepOwnerPubkeys].
  ///
  /// Collects the retractions a plain switch keeps once their account is no
  /// longer known on the device (#9772). Unattributed legacy rows (`''` or
  /// `NULL` owner) are left to the account-boundary cleanup. Returns the number
  /// of messages deleted.
  Future<int> deleteForOwnersNotIn(Set<String> keepOwnerPubkeys) {
    return (delete(directMessages)..where(
          (t) =>
              t.ownerPubkey.isNotNull() &
              t.ownerPubkey.equals('').not() &
              t.ownerPubkey.isNotIn(keepOwnerPubkeys),
        ))
        .go();
  }

  /// `true` for a row a cleanup of [ownerPubkey] may delete: every row, or,
  /// with [keepQueuedRetractions], every row but the owner's queued
  /// retractions.
  Expression<bool> _cleanupMayDelete(
    $DirectMessagesTable t,
    String ownerPubkey,
    bool keepQueuedRetractions,
  ) {
    if (!keepQueuedRetractions) return const Constant(true);
    return _queuedOwnRetraction(t, ownerPubkey).not();
  }

  /// [ownerPubkey]'s own retraction still waiting on a confirmed delivery or
  /// a Try again: it holds the kind-5 rumor, and the owner sent the message.
  /// `is_deleted` is not read: a blocked retraction is restored to the thread
  /// and still keeps its rumor for the Try again.
  ///
  /// Never NULL, so [_cleanupMayDelete] can negate it.
  Expression<bool> _queuedOwnRetraction(
    $DirectMessagesTable t,
    String ownerPubkey,
  ) =>
      t.senderPubkey.equals(ownerPubkey) &
      t.deletionRumorJson.isNotNull() &
      t.deletionPublishStatus.isNotNull() &
      t.deletionPublishStatus.isIn(retractionsShownToSender);

  /// Deletes only unattributed legacy rows when the departing account is
  /// unknown, preserving every row with a valid owner.
  Future<int> clearUnowned() {
    return (delete(
      directMessages,
    )..where((t) => t.ownerPubkey.isNull() | t.ownerPubkey.equals(''))).go();
  }
}
