// dart format width=80
import 'package:db_client/src/database/app_database.dart';
import 'package:db_client/src/database/daos/nostr_events_dao.dart';
import 'package:db_client/src/database/daos/outgoing_dms_dao.dart';
import 'package:db_client/src/database/daos/pending_view_events_dao.dart';
import 'package:db_client/src/database/tables.dart' show DmPushTicketDirection;
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'generated/schema.dart';
import 'generated/schema_v2.dart' as v2;
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v10.dart' as v10;
import 'generated/schema_v11.dart' as v11;
import 'generated/schema_v13.dart' as v13;
import 'generated/schema_v14.dart' as v14;
import 'generated/schema_v15.dart' as v15;
import 'generated/schema_v16.dart' as v16;
import 'generated/schema_v17.dart' as v17;
import 'generated/schema_v18.dart' as v18;
import 'generated/schema_v9.dart' as v9;
import 'generated/schema_v19.dart' as v19;

/// A rebuilt table moves to a new root page, so an unchanged page proves the
/// upgrade did not copy the table.
const _dmTableRootPages =
    "SELECT name, rootpage FROM sqlite_master WHERE type = 'table' "
    "AND name IN ('direct_messages', 'conversations')";

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  // Validate the historical schema before using today's conversation writer.
  Future<void> upgradeForCurrentConversationWrites(
    QueryExecutor connection,
  ) async {
    final current = AppDatabase(connection);
    addTearDown(current.close);
    await verifier.migrateAndValidate(current, current.schemaVersion);
  }

  // A snapshot from verifier.schemaAt lacks the indexes the app's own
  // normalization creates outside Drift's schema, which every installed
  // database has. Without them the damage probe calls a healthy database
  // damaged.
  Future<void> addNormalizationIndexes(
    void Function(String sql) execute,
  ) async {
    const names = legacyV1NormalizationRepairIndexes;
    final current = AppDatabase(NativeDatabase.memory());
    addTearDown(current.close);
    final rows = await current
        .customSelect(
          "SELECT sql FROM sqlite_master WHERE type = 'index' AND name IN "
          '(${List.filled(names.length, '?').join(', ')})',
          variables: [for (final name in names) Variable.withString(name)],
        )
        .get();
    expect(rows, hasLength(names.length));
    for (final row in rows) {
      // Some of them are already in the snapshot, and sqlite_master keeps
      // each statement without IF NOT EXISTS.
      execute(
        row
            .read<String>('sql')
            .replaceFirstMapped(
              RegExp('^CREATE (UNIQUE )?INDEX '),
              (m) => 'CREATE ${m[1] ?? ''}INDEX IF NOT EXISTS ',
            ),
      );
    }
  }

  Future<List<QueryRow>> draftLibraryIndexes(AppDatabase db) => db
      .customSelect(
        "SELECT sql FROM sqlite_master WHERE type = 'index' "
        "AND name = 'idx_draft_library'",
      )
      .get();

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('schema validation', () {
    test(
      'v27 group preview gains followers without changing its rejoin marker',
      () async {
        final schema = await verifier.schemaAt(27);
        // The earlier group preview used v27 for rejoined_at, before main
        // assigned v27 to my_followers.
        schema.rawDatabase.execute('DROP TABLE my_followers');
        schema.rawDatabase.execute(
          'ALTER TABLE removed_conversations ADD COLUMN rejoined_at INTEGER NULL',
        );
        final owner = 'a' * 64;
        final follower = 'b' * 64;
        final conversationId = 'c' * 64;
        schema.rawDatabase.execute(
          'INSERT INTO removed_conversations '
          '(conversation_id, owner_pubkey, removed_at, rejoined_at) '
          'VALUES (?, ?, ?, ?)',
          [conversationId, owner, 100, 200],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 28);

        expect(
          (await db.removedConversationsDao.tombstoneFor(
            conversationId: conversationId,
            ownerPubkey: owner,
          ))!.rejoinedAt,
          200,
        );
        await db.myFollowersDao.upsertAll(
          ownerPubkey: owner,
          followers: [(pubkey: follower, followedAt: 1700000000)],
          seenAt: 1700000100,
        );
        expect(await db.myFollowersDao.followersOf(owner), [
          (pubkey: follower, followedAt: 1700000000),
        ]);
      },
    );

    test(
      'canonical v27 followers and removal state survive the leave upgrade',
      () async {
        final schema = await verifier.schemaAt(27);
        final owner = 'a' * 64;
        final otherOwner = 'b' * 64;
        final follower = 'c' * 64;
        final reopened = 'd' * 64;
        final stillRemoved = 'e' * 64;
        for (final account in [owner, otherOwner]) {
          schema.rawDatabase.execute(
            'INSERT INTO my_followers '
            '(owner_pubkey, follower_pubkey, followed_at, last_seen_at) '
            'VALUES (?, ?, ?, ?)',
            [account, follower, 1700000000, 1700000100],
          );
        }
        for (final conversationId in [reopened, stillRemoved]) {
          schema.rawDatabase.execute(
            'INSERT INTO removed_conversations '
            '(conversation_id, owner_pubkey, removed_at) VALUES (?, ?, ?)',
            [conversationId, owner, 100],
          );
        }
        schema.rawDatabase.execute(
          'INSERT INTO conversations (id, participant_pubkeys, created_at, '
          'owner_pubkey, is_group) VALUES (?, ?, ?, ?, ?)',
          [reopened, '["$owner","$otherOwner"]', 150, owner, 1],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, db.schemaVersion);

        for (final account in [owner, otherOwner]) {
          expect(await db.myFollowersDao.followersOf(account), [
            (pubkey: follower, followedAt: 1700000000),
          ]);
        }
        final followerRows = await db
            .customSelect(
              'SELECT last_seen_at FROM my_followers',
            )
            .get();
        expect(followerRows, hasLength(2));
        expect(
          followerRows.map((row) => row.read<int>('last_seen_at')),
          everyElement(1700000100),
        );
        final dao = db.removedConversationsDao;
        expect(
          (await dao.tombstoneFor(
            conversationId: reopened,
            ownerPubkey: owner,
          ))!.rejoinedAt,
          100,
        );
        final removed = await dao.tombstoneFor(
          conversationId: stillRemoved,
          ownerPubkey: owner,
        );
        expect(removed, isNotNull);
        expect(removed!.removedAt, 100);
        expect(removed.rejoinedAt, isNull);
      },
    );

    test(
      'v28 gains durable account journals without losing existing rows',
      () async {
        final schema = await verifier.schemaAt(28);
        schema.rawDatabase.execute(
          'INSERT INTO sound_request_states '
          '(owner_pubkey,section,record_key,value) VALUES (?,?,?,?)',
          ['a' * 64, 'jobs', 'pending', 'keep'],
        );
        schema.rawDatabase.execute(
          'INSERT INTO removed_conversations '
          '(conversation_id,owner_pubkey,removed_at,rejoined_at) '
          'VALUES (?,?,?,?)',
          ['c' * 64, 'a' * 64, 100, 200],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);
        await verifier.migrateAndValidate(db, 29);
        expect(
          (await db.removedConversationsDao.tombstoneFor(
            conversationId: 'c' * 64,
            ownerPubkey: 'a' * 64,
          ))!.rejoinedAt,
          200,
        );
        await db.accountSyncDao.writeNotificationReads(
          'a' * 64,
          {'raw'},
          {'raw'},
          {
            'group': ['raw'],
          },
        );
        expect(
          (await db.accountSyncDao.readNotificationReads(
            'a' * 64,
          )).single.pending,
          isTrue,
        );
        expect(
          (await db.soundRequestStateDao.readAccount('a' * 64)).single.value,
          'keep',
        );
      },
    );

    test('a v21 database gains my_followers', () async {
      final schema = await verifier.schemaAt(21);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 27);
      final owner = 'a' * 64;
      final follower = 'b' * 64;
      await db.myFollowersDao.upsertAll(
        ownerPubkey: owner,
        followers: [(pubkey: follower, followedAt: 1700000000)],
        seenAt: 1700000100,
      );
      expect(await db.myFollowersDao.followersOf(owner), [
        (pubkey: follower, followedAt: 1700000000),
      ]);
    });

    test('a v22 database gains my_followers', () async {
      final schema = await verifier.schemaAt(22);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 27);
      final owner = 'a' * 64;
      final follower = 'b' * 64;
      await db.myFollowersDao.upsertAll(
        ownerPubkey: owner,
        followers: [(pubkey: follower, followedAt: 1700000000)],
        seenAt: 1700000100,
      );
      expect(await db.myFollowersDao.followersOf(owner), [
        (pubkey: follower, followedAt: 1700000000),
      ]);
    });

    test('a v23 database gains my_followers', () async {
      final schema = await verifier.schemaAt(23);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 27);
      final owner = 'a' * 64;
      final follower = 'b' * 64;
      await db.myFollowersDao.upsertAll(
        ownerPubkey: owner,
        followers: [(pubkey: follower, followedAt: 1700000000)],
        seenAt: 1700000100,
      );
      expect(await db.myFollowersDao.followersOf(owner), [
        (pubkey: follower, followedAt: 1700000000),
      ]);
    });

    test('v24 sound workflow data survives the v27 follower migration', () async {
      final schema = await verifier.schemaAt(24);
      final owner = 'a' * 64;
      schema.rawDatabase.execute(
        'INSERT INTO sound_request_states (owner_pubkey, section, record_key, value) '
        'VALUES (?, ?, ?, ?)',
        [owner, 'jobs', 'pending', 'queued workflow'],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 27);
      final soundState = await db.soundRequestStateDao.readAccount(owner);
      expect(soundState, hasLength(1));
      expect(soundState.single.section, 'jobs');
      expect(soundState.single.recordKey, 'pending');
      expect(soundState.single.value, 'queued workflow');
      await db.myFollowersDao.upsertAll(
        ownerPubkey: owner,
        followers: [(pubkey: 'b' * 64, followedAt: 1700000000)],
        seenAt: 1700000100,
      );
      expect(await db.myFollowersDao.followersOf(owner), [
        (pubkey: 'b' * 64, followedAt: 1700000000),
      ]);
    });

    for (final version in [1, 11]) {
      test('v$version schema migrates directly to v28', () async {
        final schema = await verifier.schemaAt(version);
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 28);
        await upgradeForCurrentConversationWrites(schema.newConnection());
        await db.conversationsDao.upsertConversation(
          id: 'upgraded',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageCreatedAt: 1700000105,
          ownerPubkey: 'a' * 64,
        );
        final row = await db.conversationsDao.getConversation(
          'upgraded',
          ownerPubkey: 'a' * 64,
        );
        expect(row!.lastMessageCreatedAt, 1700000105);
      });
    }

    for (final version in [1, 11]) {
      test('v$version schema migrates directly to v27', () async {
        final schema = await verifier.schemaAt(version);
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 27);
        await upgradeForCurrentConversationWrites(schema.newConnection());
        await db.conversationsDao.upsertConversation(
          id: 'upgraded',
          participantPubkeys: '["a","b"]',
          isGroup: false,
          createdAt: 1700000000,
          lastMessageCreatedAt: 1700000105,
          ownerPubkey: 'a' * 64,
        );
        final row = await db.conversationsDao.getConversation(
          'upgraded',
          ownerPubkey: 'a' * 64,
        );
        expect(row!.lastMessageCreatedAt, 1700000105);
      });
    }

    test(
      'v35 indexes verified cached events without changing their trust',
      () async {
        final schema = await verifier.schemaAt(34);
        for (final checked in [0, 1]) {
          schema.rawDatabase.execute(
            'INSERT INTO event (id, pubkey, created_at, kind, tags, content, sig, '
            'expire_at, signature_verified) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
              checked == 0 ? 'a' * 64 : 'b' * 64,
              'c' * 64,
              100 + checked,
              1,
              '[]',
              'cached',
              'd' * 128,
              4102444800,
              checked,
            ],
          );
        }
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);
        await verifier.migrateAndValidate(db, 35);
        expect(await db.nostrEventsDao.getEventCount(), 2);
        expect(await db.nostrEventsDao.getRecentVerifiedEventIdSigs(), [
          (id: 'b' * 64, sig: 'd' * 128),
        ]);
        final plan = await db
            .customSelect(
              'EXPLAIN QUERY PLAN '
              '${NostrEventsDao.recentVerifiedEventIdSigsSql}',
              variables: [Variable.withInt(50000)],
            )
            .get();
        expect(
          plan.map((row) => row.read<String>('detail')).join(' '),
          contains('idx_event_verified_created_at'),
        );
      },
    );

    test('v36 history has no recipient acknowledgment after migration', () async {
      final schema = await verifier.schemaAt(36);
      schema.rawDatabase.execute(
        'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, content, '
        'created_at, gift_wrap_id, owner_pubkey) VALUES (?,?,?,?,?,?,?)',
        ['rumor', 'thread', 'owner', 'hello', 1, 'self-wrap', 'owner'],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 37);
      final row = await db.select(db.directMessages).getSingle();
      expect(row.recipientAcceptedEnvironment, isNull);
      expect(row.giftWrapId, 'self-wrap');
    });

    test('v37 queued DMs gain is_video_share as false, keeping every field '
        'they had', () async {
      final schema = await verifier.schemaAt(37);
      final rumorId = 'a' * 64;
      final owner = 'b' * 64;
      schema.rawDatabase.execute(
        'INSERT INTO outgoing_dms (id, conversation_id, recipient_pubkey, '
        'content, created_at, rumor_event_json, recipient_wrap_status, '
        'self_wrap_status, retry_count, queued_at, owner_pubkey, environment, '
        'skip_nip04_fallback) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)',
        [
          rumorId,
          'c' * 64,
          'd' * 64,
          'queued before the upgrade',
          1700000000,
          '{"id":"$rumorId","kind":14}',
          'failed',
          'pending',
          2,
          1700000000,
          owner,
          'staging',
          1,
        ],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 38);

      final row = await db.outgoingDmsDao.getById(rumorId);
      expect(row, isNotNull);
      expect(row!.isVideoShare, isFalse);
      expect(row.skipNip04Fallback, isTrue);
      expect(row.content, 'queued before the upgrade');
      expect(row.recipientWrapStatus, OutgoingWrapStatus.failed);
      expect(row.retryCount, 2);
      expect(row.environment, 'staging');
    });

    test('v43 queued DMs gain an empty kept own copy, keeping every field '
        'they had (#11524)', () async {
      final schema = await verifier.schemaAt(43);
      final rumorId = 'a' * 64;
      final owner = 'b' * 64;
      const recipientWrap = '{"id":"recipient-wrap","kind":1059}';
      schema.rawDatabase.execute(
        'INSERT INTO outgoing_dms (id, conversation_id, recipient_pubkey, '
        'content, created_at, rumor_event_json, recipient_wrap_status, '
        'self_wrap_status, retry_count, queued_at, owner_pubkey, environment, '
        'unconfirmed_recipient_wrap_json, is_video_share) '
        'VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
        [
          rumorId,
          'c' * 64,
          'd' * 64,
          'queued before the upgrade',
          1700000000,
          '{"id":"$rumorId","kind":14}',
          'sent',
          'failed',
          1,
          1700000000,
          owner,
          'staging',
          recipientWrap,
          1,
        ],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 44);

      final row = await db.outgoingDmsDao.getById(rumorId);
      expect(row, isNotNull);
      expect(row!.unconfirmedSelfWrapJson, isNull);
      expect(row.unconfirmedRecipientWrapJson, recipientWrap);
      expect(row.selfWrapStatus, OutgoingWrapStatus.failed);
      expect(row.recipientWrapStatus, OutgoingWrapStatus.sent);
      expect(row.isVideoShare, isTrue);
      expect(row.retryCount, 1);
      expect(row.content, 'queued before the upgrade');
      expect(
        await db.outgoingDmsDao.recordUnconfirmedSelfWrap(
          id: rumorId,
          wrapJson: '{"id":"own-copy","kind":1059}',
        ),
        isTrue,
        reason: 'the upgraded row can keep the own copy it still owes',
      );
      expect(
        (await db.outgoingDmsDao.getById(rumorId))!.unconfirmedSelfWrapJson,
        '{"id":"own-copy","kind":1059}',
      );
    });

    test('v38 gift wrap ledger rows keep their dedup evidence and gain no '
        'verified alias', () async {
      final schema = await verifier.schemaAt(38);
      final wrapId = 'a' * 64;
      final owner = 'b' * 64;
      schema.rawDatabase.execute(
        'INSERT INTO processed_gift_wraps (gift_wrap_id, processed_at, '
        'owner_pubkey) VALUES (?,?,?)',
        [wrapId, 1700000000, owner],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 39);

      final row = await db.select(db.processedGiftWraps).getSingle();
      expect(row.giftWrapId, wrapId);
      expect(row.ownerPubkey, owner);
      expect(row.processedAt, 1700000000);
      expect(row.verifiedMessageId, isNull);
    });

    test('the v32 ledger rebuild leaves verified_message_id out of a v38 '
        'target', () async {
      final schema = await verifier.schemaAt(31);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 38);
    });

    test('v38 with a missing gift wrap ledger still upgrades to v39', () async {
      final schema = await verifier.schemaAt(38);
      schema.rawDatabase
        ..execute('DROP TABLE processed_gift_wraps')
        ..execute(
          'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, '
          'content, created_at, gift_wrap_id, owner_pubkey, '
          'recipient_accepted_environment) VALUES (?,?,?,?,?,?,?,?)',
          [
            'rumor',
            'thread',
            'owner',
            'hello',
            1,
            'self-wrap',
            'owner',
            'staging',
          ],
        );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 39);

      expect(await db.processedGiftWrapsDao.count(), 0);
      final message = await db.select(db.directMessages).getSingle();
      expect(message.giftWrapId, 'self-wrap');
      expect(message.recipientAcceptedEnvironment, 'staging');
    });

    test('v41 preserves legacy queued views without exact loop credit', () async {
      final schema = await verifier.schemaAt(40);
      schema.rawDatabase.execute(
        'INSERT INTO pending_view_events '
        '(id, video_id, video_pubkey, user_pubkey, watch_duration_ms, '
        'total_duration_ms, loop_count, traffic_source, status, created_at, phase) '
        "VALUES ('pending', 'video', 'author', 'viewer', 5000, 67, 5, "
        "'home', 'pending', 0, 'end')",
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 41);

      final row = await db.pendingViewEventsDao.getById('pending');
      expect(row, isNotNull);
      expect(row!.loopCount, 5);
      expect(row.watchDurationMs, 5000);
      expect(row.phase, 'end');
      expect(row.creditedLoops, isNull);
    });

    test('current schema version is 50', () {
      expect(AppDatabase(NativeDatabase.memory()).schemaVersion, 50);
    });

    test('v50 keeps a post scheduled before it, with no held events', () async {
      final schema = await verifier.schemaAt(49);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute(
        'INSERT INTO scheduled_posts (event_id, owner_pubkey, draft_id, '
        'kind, signed_event_json, publish_at, status, created_at) '
        "VALUES ('e1', 'a', 'd1', 34236, '{}', 1800000000, "
        "'scheduled', 1700000000)",
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 50);

      final kept = await db.scheduledPostsDao.getById('e1');
      expect(kept?.status.name, 'scheduled');
      expect(kept?.heldEventsJson, isNull);
    });

    test('v50 is reached from before scheduled_posts existed', () async {
      final schema = await verifier.schemaAt(17);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 50);
    });

    test('v49 keeps visits separate from actual playbacks', () async {
      final schema = await verifier.schemaAt(48);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute(
        'INSERT INTO profile_visits (owner_pubkey, profile_pubkey, visited_at) '
        "VALUES ('viewer', 'author', 4102444800000)",
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 49);
      expect(
        await db.profileVisitsDao.playbacks('viewer', ['author']),
        isEmpty,
      );
      expect(await db.select(db.profileVisits).get(), hasLength(1));
    });

    test('v48 gives an installed database the indexes its tables '
        'declare', () async {
      final schema = await verifier.schemaAt(47);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      final before = schema.rawDatabase
          .select("SELECT name FROM sqlite_master WHERE type = 'index'")
          .map((row) => row['name'] as String)
          .toSet();
      const added = {
        'idx_dm_conversation_created',
        'idx_dm_conversation_id',
        'idx_dm_sender',
        'idx_conversation_is_read',
        'idx_conversation_last_message',
        'idx_clip_draft_id',
        'idx_clip_draft_order',
        'idx_clip_recorded_at',
        'idx_draft_created_at',
        'idx_draft_last_modified',
        'idx_draft_publish_status',
        'idx_nip05_expires_at',
        'idx_pending_action_created',
        'idx_pending_action_status',
        'idx_pending_action_user',
        'idx_pending_action_user_status',
      };
      expect(before.intersection(added), isEmpty);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 48);

      final after = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .map((row) => row.read<String>('name'))
          .get();
      expect(after, containsAll(added));
    });

    test('v47 replaces the drafts list index that v46 created', () async {
      final schema = await verifier.schemaAt(46);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase
        ..execute(
          'CREATE INDEX idx_draft_library ON drafts (last_modified DESC) '
          'WHERE json_valid(data)',
        )
        ..execute(
          'INSERT INTO drafts (id, created_at, last_modified, data) '
          "VALUES ('series', 1, 1, '{\"maxOutputDurationMs\":60000}')",
        );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 47);

      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      expect(
        (await draftLibraryIndexes(db)).single.data,
        (await draftLibraryIndexes(fresh)).single.data,
      );
      final summary = (await db.draftsDao.getDraftSummaries()).single;
      expect(summary.maxOutputDurationMs, 60000);
    });

    test('v46 indexes the drafts list, past an unreadable draft', () async {
      final schema = await verifier.schemaAt(45);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      for (final (id, data) in [
        ('readable', '{"finalRenderVersion":2}'),
        ('unreadable', '{not json'),
      ]) {
        schema.rawDatabase.execute(
          'INSERT INTO drafts (id, created_at, last_modified, data) '
          'VALUES (?, 1, 1, ?)',
          [id, data],
        );
      }
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 46);

      expect(await draftLibraryIndexes(db), hasLength(1));
      final summary = (await db.draftsDao.getDraftSummaries()).single;
      expect(summary.id, 'readable');
      expect(summary.finalRenderVersion, 2);
      expect(await db.draftsDao.getDraftInventory(), hasLength(2));
    });

    test('a new and a repaired database index the drafts list', () async {
      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      expect(await draftLibraryIndexes(fresh), hasLength(1));

      final schema = await verifier.schemaAt(48);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute('DROP TABLE drafts');
      final repaired = AppDatabase(schema.newConnection());
      addTearDown(repaired.close);
      expect(await draftLibraryIndexes(repaired), hasLength(1));
    });

    test('v45 adds profile_visits and keeps the watch history', () async {
      final schema = await verifier.schemaAt(44);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute(
        'INSERT INTO seen_videos (video_id, first_seen_at, last_seen_at) '
        "VALUES ('kept-across-v45', 1, 4102444800000)",
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 45);

      expect(await db.seenVideosDao.getAllSeenIds(), {'kept-across-v45'});
      final visitedAt = DateTime(2026, 12, 16);
      await db.profileVisitsDao.recordVisit(
        ownerPubkey: 'a',
        profilePubkey: 'b',
        visitedAt: visitedAt,
      );
      expect(
        await db.profileVisitsDao.lastVisit(
          ownerPubkey: 'a',
          profilePubkey: 'b',
        ),
        visitedAt,
      );
    });

    test('v43 adds saved_effect_styles with its owner index and keeps the '
        'other saved styles', () async {
      final schema = await verifier.schemaAt(42);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute(
        'INSERT INTO saved_title_styles (id, name, style, order_index, '
        "created_at, owner_pubkey) VALUES ('kept-across-v43', 'Intro', '{}', "
        "0, 1700000000, 'a')",
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 43);

      final titles = await db.savedTitleStylesDao.getStyles();
      expect([for (final row in titles) row.id], ['kept-across-v43']);
      await db.savedEffectStylesDao.upsertStyle(
        id: 'e1',
        name: 'Series look',
        style: '{}',
        createdAt: DateTime.utc(2026, 12),
        ownerPubkey: 'a',
      );
      final effects = await db.savedEffectStylesDao.getStyles(
        ownerPubkey: 'a',
      );
      expect([for (final row in effects) row.name], ['Series look']);
      // The upgrade step creates the owner index by hand; a fresh install
      // gets it from `createAll`. Both must agree.
      final indexes = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'index' "
            "AND tbl_name = 'saved_effect_styles'",
          )
          .get();
      expect(
        [for (final row in indexes) row.data['name']],
        contains('idx_saved_effect_style_owner_pubkey'),
      );
    });

    test(
      'v43 keeps the DM tables of a healthy v42 database in place',
      () async {
        final schema = await verifier.schemaAt(42);
        await addNormalizationIndexes(schema.rawDatabase.execute);
        final before = {
          for (final row in schema.rawDatabase.select(_dmTableRootPages))
            row['name'] as String: row['rootpage'] as int,
        };
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 43);

        final after = {
          for (final row in await db.customSelect(_dmTableRootPages).get())
            row.read<String>('name'): row.read<int>('rootpage'),
        };
        expect(after, equals(before));
      },
    );

    // A v42 database repaired itself on every open, which an upgrade skips;
    // the v43 step must still bring back a push-ticket table it lost.
    test('v43 restores a push-ticket table a v42 database lost', () async {
      final schema = await verifier.schemaAt(42);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute('DROP TABLE dm_push_ticket_revocations');
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 43);

      final tables = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name = 'dm_push_ticket_revocations'",
          )
          .get();
      expect(tables, hasLength(1));
    });

    // A v43 database repaired itself on every open too, and its first v44
    // open is an upgrade, which skips that (#11524).
    test('v44 restores a push-ticket table a v43 database lost', () async {
      final schema = await verifier.schemaAt(43);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute('DROP TABLE dm_push_ticket_revocations');
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 44);

      final tables = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name = 'dm_push_ticket_revocations'",
          )
          .get();
      expect(tables, hasLength(1));
    });

    // The repair rebuilds outgoing_dms from its own SQL, so this checks the
    // table works rather than its DDL text, as the v41 cases below do.
    test('v44 restores the outgoing_dms table a v43 database lost', () async {
      final schema = await verifier.schemaAt(43);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute('DROP TABLE outgoing_dms');
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      final columns = await db
          .customSelect("SELECT name FROM pragma_table_info('outgoing_dms')")
          .map((row) => row.read<String>('name'))
          .get();

      expect(columns, contains('unconfirmed_self_wrap_json'));
      expect(await db.outgoingDmsDao.getById('none'), isNull);
    });

    test('v42 backfills push tickets from the tags of stored 1:1 '
        'messages', () async {
      final schema = await verifier.schemaAt(41);
      final owner = 'a' * 64;
      final peer = 'd' * 64;
      final received = '1' * 64;
      final issued = '2' * 64;
      schema.rawDatabase
        ..execute(
          'INSERT INTO conversations (id, participant_pubkeys, created_at, '
          'owner_pubkey) VALUES (?,?,?,?)',
          ['room', '["$owner","$peer"]', 10, owner],
        )
        ..execute(
          'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, '
          'content, created_at, gift_wrap_id, owner_pubkey, tags_json) '
          'VALUES (?,?,?,?,?,?,?,?)',
          [
            'in',
            'room',
            peer,
            'hello',
            20,
            'wrap-in',
            owner,
            '[["p","$owner"],["dm_push_ticket","$received"]]',
          ],
        )
        ..execute(
          'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, '
          'content, created_at, gift_wrap_id, owner_pubkey, tags_json) '
          'VALUES (?,?,?,?,?,?,?,?)',
          [
            'out',
            'room',
            owner,
            'hi back',
            30,
            'wrap-out',
            owner,
            '[["p","$peer"],["dm_push_ticket","$issued"]]',
          ],
        );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 42);

      expect(
        await db.dmPushTicketsDao.newestTicket(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.received,
        ),
        received,
      );
      expect(
        await db.dmPushTicketsDao.newestTicket(
          ownerPubkey: owner,
          peerPubkey: peer,
          direction: DmPushTicketDirection.issued,
        ),
        issued,
      );
      for (final direction in DmPushTicketDirection.values) {
        expect(
          await db.dmPushTicketsDao.newestTicketForService(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: direction,
            notifyUrl: 'https://relay.example/api/dm/notify',
          ),
          isNull,
          reason: '$direction',
        );
      }
    });

    test('v42 backfills the endpoint each three-element ticket tag '
        'binds', () async {
      final schema = await verifier.schemaAt(41);
      final owner = 'a' * 64;
      final peer = 'd' * 64;
      final received = '1' * 64;
      final issued = '2' * 64;
      const endpoint = 'https://relay.example/api/dm/notify';
      schema.rawDatabase
        ..execute(
          'INSERT INTO conversations (id, participant_pubkeys, created_at, '
          'owner_pubkey) VALUES (?,?,?,?)',
          ['room', '["$owner","$peer"]', 10, owner],
        )
        ..execute(
          'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, '
          'content, created_at, gift_wrap_id, owner_pubkey, tags_json) '
          'VALUES (?,?,?,?,?,?,?,?)',
          [
            'in',
            'room',
            peer,
            'hello',
            20,
            'wrap-in',
            owner,
            '[["p","$owner"],["dm_push_ticket","$received","$endpoint"]]',
          ],
        )
        ..execute(
          'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, '
          'content, created_at, gift_wrap_id, owner_pubkey, tags_json) '
          'VALUES (?,?,?,?,?,?,?,?)',
          [
            'out',
            'room',
            owner,
            'hi back',
            30,
            'wrap-out',
            owner,
            '[["p","$peer"],["dm_push_ticket","$issued","$endpoint"]]',
          ],
        );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 42);

      for (final (direction, ticket) in [
        (DmPushTicketDirection.received, received),
        (DmPushTicketDirection.issued, issued),
      ]) {
        expect(
          await db.dmPushTicketsDao.newestTicketForService(
            ownerPubkey: owner,
            peerPubkey: peer,
            direction: direction,
            notifyUrl: endpoint,
          ),
          equals(ticket),
          reason: '$direction',
        );
      }
    });

    for (final (previousVersion, missingTable, historicalOutbox) in [
      (41, false, false),
      (42, false, false),
      (41, true, false),
      (42, true, false),
      (42, false, true),
    ]) {
      final missing = missingTable ? 'table' : 'column';
      final shape = historicalOutbox ? 'historical v42 notify outbox' : missing;
      test('v42 clears pre-binding notify proofs exactly once when opening '
          'a v$previousVersion database with $shape', () async {
        final schema = await verifier.schemaAt(42);
        final owner = 'a' * 64;
        final peer = 'e' * 64;
        final ticket = '1' * 64;
        final outgoingId = 'c' * 64;
        final messageId = 'd' * 64;
        const newBody = '{"request":"after binding"}';
        const newProof = '{"proof":"after binding"}';
        schema.rawDatabase
          ..execute('ALTER TABLE dm_push_tickets DROP COLUMN notify_url')
          // An older app can lower user_version with the v42 tables in place.
          ..execute('PRAGMA user_version = $previousVersion')
          ..execute(
            'INSERT INTO dm_push_tickets '
            '(owner_pubkey, peer_pubkey, direction, ticket, updated_at) '
            'VALUES (?, ?, ?, ?, ?)',
            [owner, peer, 'received', ticket, 100],
          )
          ..execute(
            'INSERT INTO outgoing_dms (id, conversation_id, recipient_pubkey, '
            'content, created_at, rumor_event_json, owner_pubkey, queued_at, '
            'recipient_wrap_status, self_wrap_status, '
            'unconfirmed_recipient_wrap_json) '
            "VALUES (?, 'room', ?, 'queued', 100, '{}', ?, 100, "
            "'pending', 'pending', 'saved-wrap')",
            [outgoingId, peer, owner],
          )
          ..execute(
            'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, '
            'content, created_at, gift_wrap_id, owner_pubkey) '
            "VALUES (?, 'room', ?, 'received', 100, 'message-wrap', ?)",
            [messageId, peer, owner],
          )
          ..execute(
            'INSERT INTO dm_notify_requests (owner_pubkey, wrap_id, '
            'outgoing_id, request_body, proof_json, expires_at, delivered) '
            "VALUES (?, 'pending', ?, 'body', 'proof', 4102444800, 0), "
            "(?, 'delivered', NULL, 'body', 'proof', 4102444800, 1)",
            [owner, outgoingId, peer],
          );
        if (historicalOutbox) {
          // These and the absent notify_url are the complete schema differences
          // from 36566abf45361c595c8ab721894fe431a7bb33d9, before ACK watches.
          schema.rawDatabase
            ..execute('DROP TABLE dm_push_ticket_handoffs')
            ..execute('ALTER TABLE dm_push_tickets DROP COLUMN locally_minted')
            ..execute(
              'ALTER TABLE dm_push_tickets DROP COLUMN earliest_rumor_created_at',
            )
            ..execute(
              'ALTER TABLE dm_notify_requests DROP COLUMN ack_watch_until',
            );
        }
        if (missingTable) {
          schema.rawDatabase.execute('DROP TABLE dm_push_tickets');
        }
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);
        final rows = await db.dmPushTicketsDao.ticketsFor(
          ownerPubkey: owner,
          direction: DmPushTicketDirection.received,
        );
        if (missingTable) {
          expect(rows, isEmpty);
        } else {
          expect(rows.single.ticket == ticket, isTrue);
          expect(rows.single.notifyUrl, isNull);
        }
        final requests = await db.select(db.dmNotifyRequests).get();
        expect(requests.length, 0);
        final outbox = await db.outgoingDmsDao.getById(outgoingId);
        expect(outbox!.unconfirmedRecipientWrapJson, 'saved-wrap');
        final message = await db.directMessagesDao.getMessageById(
          messageId,
          ownerPubkey: owner,
        );
        expect(message!.content, 'received');

        await db.dmNotifyRequestsDao.keep(
          ownerPubkey: owner,
          wrapId: 'after-binding',
          outgoingId: outgoingId,
          requestBody: newBody,
          proofJson: newProof,
          expiresAt: 4102444800,
          ackWatchUntil: 4102444700,
        );
        await db.close();
        schema.rawDatabase.execute('PRAGMA user_version = $previousVersion');
        final reopened = AppDatabase(schema.newConnection());
        addTearDown(reopened.close);
        final kept = await reopened.dmNotifyRequestsDao.find(
          owner,
          'after-binding',
        );
        expect(kept!.requestBody == newBody, isTrue);
        expect(kept.proofJson == newProof, isTrue);
        expect(kept.ackWatchUntil, 4102444700);
      });
    }

    // A development build created dm_notify_requests under v42 without
    // ack_watch_until, and every request stored since names it. That build
    // had no handoff table and no notify_url. One open by a later build could
    // add both and still leave the column out.
    for (final (previousVersion, openedLater) in [
      (42, false),
      (42, true),
      (41, true),
    ]) {
      final shape = openedLater
          ? 'after a later build bound it to alert endpoints'
          : 'as that build left it';
      test('v42 stores a DM alert request in a development database at '
          'version $previousVersion whose request table lacks '
          'ack_watch_until, $shape', () async {
        final schema = await verifier.schemaAt(42);
        await addNormalizationIndexes(schema.rawDatabase.execute);
        final owner = 'a' * 64;
        schema.rawDatabase
          ..execute(
            'ALTER TABLE dm_notify_requests DROP COLUMN ack_watch_until',
          )
          // An older app can lower user_version with the v42 tables in place.
          ..execute('PRAGMA user_version = $previousVersion');
        if (!openedLater) {
          schema.rawDatabase
            ..execute('ALTER TABLE dm_push_tickets DROP COLUMN notify_url')
            ..execute('DROP TABLE dm_push_ticket_handoffs');
        }
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await db.dmNotifyRequestsDao.keep(
          ownerPubkey: owner,
          wrapId: 'after-the-column',
          outgoingId: null,
          requestBody: '{"request":"after the column"}',
          proofJson: '{"proof":"after the column"}',
          expiresAt: 4102444800,
          ackWatchUntil: 4102444700,
        );

        final kept = await db.dmNotifyRequestsDao.find(
          owner,
          'after-the-column',
        );
        expect(kept?.ackWatchUntil, equals(4102444700));
      });
    }

    // Development builds created dm_push_ticket_handoffs under v42 without
    // first_queued_at and revocation_check_since, and later ones without the
    // second alone. Recording a handoff names the first and deferring a
    // revocation the second. Those builds had no notify_url either. One open
    // by a later build could add it and still leave the handoff columns out.
    for (final missing in [
      ['first_queued_at', 'revocation_check_since'],
      ['revocation_check_since'],
    ]) {
      for (final (previousVersion, openedLater) in [
        (42, false),
        (42, true),
        (41, true),
      ]) {
        final shape = openedLater
            ? 'after a later build bound it to alert endpoints'
            : 'as that build left it';
        test('v42 records a ticket handoff and defers its revocation in a '
            'development database at version $previousVersion whose handoff '
            'table lacks ${missing.join(' and ')}, $shape', () async {
          final schema = await verifier.schemaAt(42);
          await addNormalizationIndexes(schema.rawDatabase.execute);
          final owner = 'a' * 64;
          final peer = 'd' * 64;
          for (final column in missing) {
            schema.rawDatabase.execute(
              'ALTER TABLE dm_push_ticket_handoffs DROP COLUMN $column',
            );
          }
          // An older app can lower user_version with the v42 tables in place.
          schema.rawDatabase.execute('PRAGMA user_version = $previousVersion');
          if (!openedLater) {
            schema.rawDatabase.execute(
              'ALTER TABLE dm_push_tickets DROP COLUMN notify_url',
            );
          }
          final db = AppDatabase(schema.newConnection());
          addTearDown(db.close);
          final tickets = db.dmPushTicketsDao;

          await tickets.recordHandoffQueued(
            ownerPubkey: owner,
            peerPubkey: peer,
            ticketHash: 'handed-over-hash',
            queuedAt: 100,
          );
          await tickets.deferRevocationCheck(
            ownerPubkey: owner,
            peerPubkey: peer,
            since: 200,
          );

          final row = (await tickets.handoffsFor(owner)).single;
          expect(row.firstQueuedAt, equals(100));
          expect(await tickets.deferredRevocationChecks(owner), equals([peer]));
        });
      }
    }

    test('v42 independently repairs unknown authenticated ticket time '
        'without purging bound proofs', () async {
      final schema = await verifier.schemaAt(42);
      final columns = schema.rawDatabase.select(
        'PRAGMA table_info(dm_push_tickets)',
      );
      if (columns.any((row) => row['name'] == 'earliest_rumor_created_at')) {
        schema.rawDatabase.execute(
          'ALTER TABLE dm_push_tickets DROP COLUMN earliest_rumor_created_at',
        );
      }
      schema.rawDatabase
        ..execute(
          'INSERT INTO dm_push_tickets '
          '(owner_pubkey, peer_pubkey, direction, ticket, notify_url, updated_at) '
          "VALUES ('owner', 'peer', 'issued', ?, ?, 100)",
          ['1' * 64, 'https://example.org/notify'],
        )
        ..execute(
          'INSERT INTO dm_notify_requests '
          '(owner_pubkey, wrap_id, request_body, proof_json, expires_at) '
          "VALUES ('owner', 'wrap', 'original body', 'original proof', 4102444800)",
        );
      final first = AppDatabase(schema.newConnection());
      final row = await first.select(first.dmPushTicketEntries).getSingle();
      expect(row.earliestRumorCreatedAt, isNull);
      expect(row.updatedAt, 100);
      expect(row.notifyUrl, 'https://example.org/notify');
      await first
          .update(first.dmPushTicketEntries)
          .write(
            const DmPushTicketEntriesCompanion(
              earliestRumorCreatedAt: Value(500),
            ),
          );
      await first.close();
      final reopened = AppDatabase(schema.newConnection());
      addTearDown(reopened.close);
      expect(
        (await reopened.select(reopened.dmPushTicketEntries).getSingle())
            .earliestRumorCreatedAt,
        500,
      );
      final proof = await reopened.dmNotifyRequestsDao.find('owner', 'wrap');
      expect(proof!.requestBody, 'original body');
      expect(proof.proofJson, 'original proof');
    });

    for (final sourceVersion in [41, 42]) {
      test('repairs older bound ticket and handoff rows on v$sourceVersion '
          'without losing the bound notify outbox', () async {
        // Carry the runtime indexes as well as the Drift tables so the
        // non-damage path is exercised with only development columns absent.
        final schema = await verifier.schemaAt(1);
        final previous = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(previous, 42);
        await previous.close();
        schema.rawDatabase
          ..execute('PRAGMA user_version = $sourceVersion')
          ..execute('ALTER TABLE dm_push_tickets DROP COLUMN locally_minted')
          ..execute(
            'ALTER TABLE dm_push_tickets DROP COLUMN earliest_rumor_created_at',
          )
          ..execute(
            'ALTER TABLE dm_push_ticket_handoffs '
            'DROP COLUMN hard_revoked_through',
          )
          ..execute(
            'INSERT INTO dm_push_tickets '
            '(owner_pubkey, peer_pubkey, direction, ticket, notify_url, '
            "updated_at) VALUES ('owner', 'peer', 'issued', ?, ?, 100)",
            ['1' * 64, 'https://example.org/notify'],
          )
          ..execute(
            'INSERT INTO dm_push_ticket_handoffs '
            '(owner_pubkey, peer_pubkey, capable_at) '
            "VALUES ('owner', 'peer', 123)",
          )
          ..execute(
            'INSERT INTO dm_notify_requests '
            '(owner_pubkey, wrap_id, request_body, proof_json, expires_at) '
            "VALUES ('owner', 'wrap', 'body', 'proof', 4102444800)",
          );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        final ticket = await db.select(db.dmPushTicketEntries).getSingle();
        expect(ticket.locallyMinted, isFalse);
        expect(ticket.notifyUrl, 'https://example.org/notify');
        final handoff = await db.select(db.dmPushTicketHandoffs).getSingle();
        expect(handoff.capableAt, 123);
        expect(handoff.hardRevokedThrough, isNull);
        await db
            .update(db.dmPushTicketHandoffs)
            .write(
              const DmPushTicketHandoffsCompanion(
                hardRevokedThrough: Value(456),
              ),
            );
        expect(
          (await db.select(db.dmPushTicketHandoffs).getSingle())
              .hardRevokedThrough,
          456,
        );
        final request = await db.dmNotifyRequestsDao.find('owner', 'wrap');
        expect(request!.requestBody == 'body', isTrue);
        expect(request.proofJson == 'proof', isTrue);
        expect(db.pushTicketBackfillIssue, isNull);
      });
    }

    test(
      'v42 repairs a notify outbox whose binding cutover already ran',
      () async {
        final schema = await verifier.schemaAt(42);
        schema.rawDatabase.execute(
          'ALTER TABLE dm_notify_requests DROP COLUMN ack_watch_until',
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await db.dmNotifyRequestsDao.keep(
          ownerPubkey: 'owner',
          wrapId: 'after-repair',
          outgoingId: null,
          requestBody: 'body',
          proofJson: 'proof',
          expiresAt: 4102444800,
          ackWatchUntil: 4102444700,
        );

        final row = await db.dmNotifyRequestsDao.find('owner', 'after-repair');
        expect(row!.ackWatchUntil, 4102444700);
      },
    );

    test(
      'v42 leaves unrelated clip data alone on a healthy v41 upgrade',
      () async {
        // Exercise a real v41 with its runtime indexes, which Drift's table
        // snapshots omit. The legacy repair copies filePath out of clip JSON.
        final schema = await verifier.schemaAt(1);
        final previous = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(previous, 41);
        await previous.close();
        schema.rawDatabase.execute(
          'INSERT INTO clips (id, duration_ms, recorded_at, data) '
          "VALUES ('clip', 10, 100, ?)",
          ['{"filePath":"local-only.mp4"}'],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 42);

        final row = await db
            .customSelect(
              "SELECT file_path FROM clips WHERE id = 'clip'",
            )
            .getSingle();
        expect(row.readNullable<String>('file_path'), isNull);
      },
    );

    test('v42 repairs a v41 database that has lost direct_messages during '
        'the upgrade', () async {
      final schema = await verifier.schemaAt(41);
      schema.rawDatabase.execute('DROP TABLE direct_messages');
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      // Opening runs the upgrade: it must not throw.
      expect(
        await db.dmPushTicketsDao.ticketsFor(
          ownerPubkey: 'a' * 64,
          direction: DmPushTicketDirection.issued,
        ),
        isEmpty,
      );
      // The first upgraded session can use DMs immediately.
      expect(
        await db.directMessagesDao.getMessageById('none', ownerPubkey: ''),
        isNull,
      );
      expect(db.pushTicketBackfillIssue, isNull);
    });

    for (final table in ['conversations', 'outgoing_dms']) {
      test('v42 repairs a v41 database that has lost $table during '
          'the upgrade', () async {
        final schema = await verifier.schemaAt(41);
        schema.rawDatabase.execute('DROP TABLE $table');
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        expect(
          await db.customSelect('SELECT COUNT(*) AS n FROM $table').get(),
          hasLength(1),
        );
        expect(db.pushTicketBackfillIssue, isNull);
      });
    }

    // The repair rebuilds every DM table and rewrites stored rows, so an
    // upgrade runs it only for damage it finds, never because the database
    // is behind.
    for (final from in [36, 37, 38, 39, 40, 41]) {
      test('v42 keeps the DM tables of a healthy v$from database in '
          'place', () async {
        final schema = await verifier.schemaAt(from);
        await addNormalizationIndexes(schema.rawDatabase.execute);
        final before = {
          for (final row in schema.rawDatabase.select(_dmTableRootPages))
            row['name'] as String: row['rootpage'] as int,
        };
        expect(
          before.keys,
          unorderedEquals(['conversations', 'direct_messages']),
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 42);

        final after = {
          for (final row in await db.customSelect(_dmTableRootPages).get())
            row.read<String>('name'): row.read<int>('rootpage'),
        };
        expect(after, equals(before));
      });
    }

    test('v42 leaves a queued view without an addressable d tag as it '
        'was', () async {
      final schema = await verifier.schemaAt(41);
      await addNormalizationIndexes(schema.rawDatabase.execute);
      schema.rawDatabase.execute(
        'INSERT INTO pending_view_events '
        '(id, video_id, video_pubkey, video_vine_id, user_pubkey, '
        'watch_duration_ms, total_duration_ms, loop_count, traffic_source, '
        'status, created_at, phase) '
        "VALUES ('queued', 'video', 'author', 'vine123', 'viewer', 5000, "
        "6000, 1, 'home', 'pending', 0, 'end')",
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 42);

      final row = await db.pendingViewEventsDao.getById('queued');
      expect(row, isNotNull);
      expect(row!.videoVineId, equals('vine123'));
      expect(row.videoAddressableDTag, isNull);
    });

    test('v42 upgrades a v41 database the backfill fails on, and names only '
        'the kind of failure', () async {
      final schema = await verifier.schemaAt(41);
      // A ticket table left behind in the wrong shape: the backfill's insert
      // names a column it does not have.
      schema.rawDatabase.execute(
        'CREATE TABLE dm_push_tickets (owner_pubkey TEXT NOT NULL)',
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      // Opening runs the upgrade: it must not throw.
      await db.customSelect('SELECT 1').get();

      expect(db.pushTicketBackfillIssue, equals('SqliteException'));
    });

    test('v42 adds an empty DM alert request table and keeps queued DMs '
        'with their unconfirmed wrap', () async {
      final schema = await verifier.schemaAt(41);
      final rumorId = 'a' * 64;
      schema.rawDatabase.execute(
        'INSERT INTO outgoing_dms (id, conversation_id, recipient_pubkey, '
        'content, created_at, rumor_event_json, recipient_wrap_status, '
        'self_wrap_status, retry_count, queued_at, owner_pubkey, '
        'unconfirmed_recipient_wrap_json) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)',
        [
          rumorId,
          'c' * 64,
          'd' * 64,
          'queued before the upgrade',
          1700000000,
          '{"id":"$rumorId","kind":14}',
          'pending',
          'pending',
          1,
          1700000000,
          'e' * 64,
          '{"id":"wrap","kind":1059}',
        ],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 42);

      expect(await db.dmNotifyRequestsDao.deliveredFor('e' * 64), isEmpty);
      expect(await db.dmPushTicketsDao.handoffsFor('e' * 64), isEmpty);
      final row = await db.outgoingDmsDao.getById(rumorId);
      expect(row!.unconfirmedRecipientWrapJson, '{"id":"wrap","kind":1059}');
      expect(row.content, 'queued before the upgrade');
    });

    test('a v41 target gains no push ticket table', () async {
      final schema = await verifier.schemaAt(40);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 41);

      // migrateAndValidate ignores tables the target schema does not have.
      final v42Tables = [
        db.dmPushTicketEntries.actualTableName,
        db.dmPushTicketRevocations.actualTableName,
        db.dmNotifyRequests.actualTableName,
        db.dmPushTicketHandoffs.actualTableName,
      ];
      final present = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN "
            '(${List.filled(v42Tables.length, '?').join(', ')})',
            variables: [
              for (final name in v42Tables) Variable.withString(name),
            ],
          )
          .get();
      expect(present, isEmpty);
    });

    test(
      'v41 upgrade recreates missing pending_view_events with credited_loops',
      () async {
        final schema = await verifier.schemaAt(40);
        schema.rawDatabase.execute('DROP TABLE pending_view_events');
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 41);

        final indexes = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type='index' "
              "AND tbl_name='pending_view_events'",
            )
            .get();
        expect(
          indexes.map((row) => row.read<String>('name')),
          containsAll(<String>[
            'idx_pending_view_events_user_status',
            'idx_pending_view_events_created_at',
          ]),
        );

        await db.pendingViewEventsDao.enqueue(
          PendingViewEvent(
            id: 'recreated',
            videoId: 'video',
            videoPubkey: 'author',
            userPubkey: 'viewer',
            watchDurationMs: 5000,
            totalDurationMs: 6000,
            loopCount: 0,
            creditedLoops: 0.25,
            phase: 'end',
            trafficSource: 'home',
            status: PendingViewEventStatus.pending,
            createdAt: DateTime.utc(2026, 12, 4),
          ),
        );

        final row = await db.pendingViewEventsDao.getById('recreated');
        expect(row, isNotNull);
        expect(row!.creditedLoops, 0.25);
      },
    );

    test('v40 preserves a legacy preview without asserting a message ID', () async {
      final schema = await verifier.schemaAt(39);
      schema.rawDatabase.execute(
        'INSERT INTO conversations (id, participant_pubkeys, created_at, owner_pubkey, '
        'last_message_content, last_message_timestamp, last_message_sender_pubkey) '
        'VALUES (?,?,?,?,?,?,?)',
        ['room', '[]', 10, 'owner', 'kept preview', 10, 'sender'],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 40);
      final row = await db.conversationsDao.getConversation(
        'room',
        ownerPubkey: 'owner',
      );
      expect(row?.lastMessageContent, 'kept preview');
      expect(row?.lastMessageId, isNull);
    });

    test('v34 gives a queued DM a place for an unconfirmed recipient wrap, '
        'keeping the row it belongs to', () async {
      final schema = await verifier.schemaAt(33);
      final rumorId = 'a' * 64;
      final owner = 'b' * 64;
      schema.rawDatabase.execute(
        'INSERT INTO outgoing_dms (id, conversation_id, recipient_pubkey, '
        'content, created_at, rumor_event_json, recipient_wrap_status, '
        'self_wrap_status, retry_count, queued_at, owner_pubkey) '
        'VALUES (?,?,?,?,?,?,?,?,?,?,?)',
        [
          rumorId,
          'c' * 64,
          'd' * 64,
          'queued before the upgrade',
          1700000000,
          '{"id":"$rumorId","kind":14}',
          'pending',
          'pending',
          1,
          1700000000,
          owner,
        ],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 34);

      // Reopen at the current schema before using the current outbox mapper.
      await db.close();
      final current = AppDatabase(schema.newConnection());
      addTearDown(current.close);
      await verifier.migrateAndValidate(current, current.schemaVersion);
      final row = await current.outgoingDmsDao.getById(rumorId);
      expect(row!.content, 'queued before the upgrade');
      expect(row.retryCount, 1);
      expect(row.unconfirmedRecipientWrapJson, isNull);
    });

    test('v32 cached events survive without a verification record', () async {
      final schema = await verifier.schemaAt(32);
      final id = 'a' * 64;
      schema.rawDatabase.execute(
        'INSERT INTO event (id, pubkey, created_at, kind, tags, content, sig, '
        'expire_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [id, 'b' * 64, 100, 1, '[]', 'cached', 'c' * 128, 4102444800],
      );
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 33);

      expect(await db.nostrEventsDao.getEventCount(), 1);
      expect(await db.nostrEventsDao.getRecentVerifiedEventIdSigs(), isEmpty);
    });

    test(
      'v32 keys the dedup ledger per account, keeping every recorded row',
      () async {
        final schema = await verifier.schemaAt(31);
        final ownerA = 'a' * 64;
        final ownerB = 'b' * 64;
        final wrapId = 'c' * 64;
        const insertRow =
            'INSERT INTO processed_gift_wraps '
            '(gift_wrap_id, processed_at, owner_pubkey) VALUES (?,?,?)';
        schema.rawDatabase
          ..execute(insertRow, [wrapId, 100, ownerA])
          ..execute(insertRow, ['d' * 64, 101, null]);
        expect(
          () => schema.rawDatabase.execute(insertRow, [wrapId, 102, ownerB]),
          throwsA(anything),
          reason: 'precondition: the v31 key lets one account hold an id',
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 32);

        final dao = db.processedGiftWrapsDao;
        expect(await dao.count(), 2, reason: 'no recorded row is lost');
        expect(
          await dao.hasGiftWrapForOwner(
            giftWrapId: wrapId,
            ownerPubkey: ownerA,
          ),
          isTrue,
        );
        expect(
          await dao.hasGiftWrapForOwner(
            giftWrapId: 'd' * 64,
            ownerPubkey: ownerB,
          ),
          isTrue,
          reason:
              'a row with no owner is backfilled and still counts as the '
              "account's own",
        );
        await dao.record(giftWrapId: wrapId, ownerPubkey: ownerB);
        expect(
          await dao.hasGiftWrapForOwner(
            giftWrapId: wrapId,
            ownerPubkey: ownerB,
          ),
          isTrue,
          reason: 'the second account now remembers the same id itself',
        );
        expect(await dao.count(), 3);
      },
    );

    test(
      'v32 lets two accounts hold one gift-wrap id, keeping the rows already '
      'stored',
      () async {
        final schema = await verifier.schemaAt(31);
        final ownerA = 'a' * 64;
        final ownerB = 'b' * 64;
        final wrapId = 'c' * 64;
        const insertMessage =
            'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, '
            'content, created_at, gift_wrap_id, owner_pubkey) '
            'VALUES (?,?,?,?,?,?,?)';
        // The snapshot carries no hand-written indexes, so give it the one a
        // shipped v31 install holds.
        schema.rawDatabase
          ..execute(
            'CREATE UNIQUE INDEX idx_dm_gift_wrap_id '
            'ON direct_messages (gift_wrap_id)',
          )
          ..execute(insertMessage, [
            'rumor_a',
            'd' * 64,
            ownerA,
            'sent to b',
            1700000000,
            wrapId,
            ownerA,
          ]);
        expect(
          () => schema.rawDatabase.execute(insertMessage, [
            'rumor_a',
            'e' * 64,
            ownerA,
            'sent to b',
            1700000000,
            wrapId,
            ownerB,
          ]),
          throwsA(anything),
          reason: 'precondition: the v31 index lets one account hold a wrap id',
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 32);

        expect(
          await db.directMessagesDao.hasGiftWrap(wrapId, ownerPubkey: ownerA),
          isTrue,
          reason: 'the row stored before the upgrade is kept',
        );
        expect(
          await db.directMessagesDao.insertMessage(
            id: 'rumor_a',
            conversationId: 'e' * 64,
            senderPubkey: ownerA,
            content: 'sent to b',
            createdAt: 1700000000,
            giftWrapId: wrapId,
            ownerPubkey: ownerB,
          ),
          isTrue,
          reason: 'the second account keeps its own copy of the same wrap id',
        );
        expect(
          await db.directMessagesDao.insertMessage(
            id: 'rumor_a_again',
            conversationId: 'd' * 64,
            senderPubkey: ownerA,
            content: 'sent to b',
            createdAt: 1700000000,
            giftWrapId: wrapId,
            ownerPubkey: ownerA,
          ),
          isFalse,
          reason: 'a wrap id still dedups within one account',
        );
      },
    );

    test(
      'v31 gives queued DM reactions and retractions a held-wrap record, '
      'keeping the rows they belong to',
      () async {
        final schema = await verifier.schemaAt(30);
        final owner = 'a' * 64;
        final reactionId = 'b' * 64;
        final messageId = 'c' * 64;
        schema.rawDatabase
          ..execute(
            'INSERT INTO dm_message_reactions (id, conversation_id, '
            'target_message_id, target_message_author, reactor_pubkey, emoji, '
            'created_at, owner_pubkey, rumor_event_json, publish_status, '
            'recipient_pubkeys) VALUES (?,?,?,?,?,?,?,?,?,?,?)',
            [
              reactionId,
              'd' * 64,
              messageId,
              'e' * 64,
              owner,
              '🔥',
              1700000000,
              owner,
              '{"kind":7}',
              'pending',
              '["${'e' * 64}"]',
            ],
          )
          ..execute(
            'INSERT INTO direct_messages (id, conversation_id, sender_pubkey, '
            'content, created_at, gift_wrap_id, owner_pubkey, is_deleted, '
            'deletion_rumor_json, deletion_publish_status) '
            'VALUES (?,?,?,?,?,?,?,?,?,?)',
            [
              messageId,
              'd' * 64,
              owner,
              'retracted',
              1700000000,
              'f' * 64,
              owner,
              1,
              '{"kind":5}',
              'deletion_pending',
            ],
          );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 31);

        final reaction = await db.dmReactionsDao.getById(
          id: reactionId,
          ownerPubkey: owner,
        );
        expect(reaction!.rumorEventJson, '{"kind":7}');
        expect(reaction.heldReactionWraps, isNull);
        expect(reaction.heldRemovalWraps, isNull);
        final message = await db.directMessagesDao.getMessageById(
          messageId,
          ownerPubkey: owner,
        );
        expect(message!.deletionRumorJson, '{"kind":5}');
        expect(message.heldDeletionWraps, isNull);
        // A read cannot tell a missing nullable column from an empty one; a
        // write names the column, so it throws unless the upgrade added it.
        expect(
          await db.dmReactionsDao.recordHeldReactionWrap(
            id: reactionId,
            ownerPubkey: owner,
            recipientPubkey: 'e' * 64,
            wrapEventId: '1' * 64,
          ),
          isTrue,
        );
        expect(
          await db.directMessagesDao.recordHeldDeletionWrap(
            messageId,
            recipientPubkey: 'e' * 64,
            wrapEventId: '2' * 64,
            ownerPubkey: owner,
          ),
          isTrue,
        );
      },
    );

    for (final version in [1, 11]) {
      test(
        'v$version schema migrates directly to the current version, through '
        'the v12 rebuild of direct_messages',
        () async {
          final schema = await verifier.schemaAt(version);
          final db = AppDatabase(schema.newConnection());
          addTearDown(db.close);

          await verifier.migrateAndValidate(db, db.schemaVersion);
        },
      );
    }

    test(
      'a v26 conversation reopened since its removal counts as rejoined '
      'at the removal after the v28 upgrade',
      () async {
        final schema = await verifier.schemaAt(26);
        final owner = 'a' * 64;
        final reopened = 'c' * 64;
        final stillRemoved = 'd' * 64;
        for (final conversationId in [reopened, stillRemoved]) {
          schema.rawDatabase.execute(
            'INSERT INTO removed_conversations '
            '(conversation_id, owner_pubkey, removed_at) VALUES (?, ?, ?)',
            [conversationId, owner, 100],
          );
        }
        schema.rawDatabase.execute(
          'INSERT INTO conversations (id, participant_pubkeys, created_at, '
          'owner_pubkey, is_group) VALUES (?, ?, ?, ?, ?)',
          [reopened, '["$owner","${'b' * 64}","${'e' * 64}"]', 150, owner, 1],
        );
        // Another account's copy of the room says nothing about this one.
        schema.rawDatabase.execute(
          'INSERT INTO conversations (id, participant_pubkeys, created_at, '
          'owner_pubkey, is_group) VALUES (?, ?, ?, ?, ?)',
          [stillRemoved, '["${'f' * 64}","${'b' * 64}"]', 150, 'f' * 64, 1],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 28);

        final dao = db.removedConversationsDao;
        expect(
          (await dao.tombstoneFor(
            conversationId: reopened,
            ownerPubkey: owner,
          ))!.rejoinedAt,
          100,
        );
        final removed = await dao.tombstoneFor(
          conversationId: stillRemoved,
          ownerPubkey: owner,
        );
        expect(removed, isNotNull);
        expect(removed!.rejoinedAt, isNull);
      },
    );

    test(
      'v26 removed conversations survive the v28 upgrade without a rejoin',
      () async {
        final schema = await verifier.schemaAt(26);
        final owner = 'a' * 64;
        final conversationId = 'c' * 64;
        schema.rawDatabase.execute(
          'INSERT INTO removed_conversations '
          '(conversation_id, owner_pubkey, removed_at) VALUES (?, ?, ?)',
          [conversationId, owner, 100],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 28);

        final dao = db.removedConversationsDao;
        final tombstone = await dao.tombstoneFor(
          conversationId: conversationId,
          ownerPubkey: owner,
        );
        expect(tombstone, isNotNull);
        expect(tombstone!.removedAt, 100);
        expect(tombstone.rejoinedAt, isNull);
        expect(
          await dao.markRejoined(
            conversationId: conversationId,
            ownerPubkey: owner,
            at: 200,
          ),
          isTrue,
        );
        expect(
          (await dao.tombstoneFor(
            conversationId: conversationId,
            ownerPubkey: owner,
          ))!.rejoinedAt,
          200,
        );
      },
    );

    test(
      'v25 dismissals, read cursors and sound requests survive the v26 '
      'upgrade, which adds the preview created_at',
      () async {
        final schema = await verifier.schemaAt(25);
        final owner = 'a' * 64;
        final otherOwner = 'd' * 64;
        final dismissedId = 'c' * 64;
        final openId = 'e' * 64;
        schema.rawDatabase.execute(
          'INSERT INTO sound_request_states '
          '(owner_pubkey, section, record_key, value) VALUES (?, ?, ?, ?)',
          [owner, 'jobs', 'pending', '{"status":"pending"}'],
        );
        for (final (id, dismissed, read, cursor, latest) in [
          (dismissedId, 1, 1, 200, 200),
          (openId, 0, 0, 150, 180),
        ]) {
          schema.rawDatabase.execute(
            'INSERT INTO conversations (id, participant_pubkeys, created_at, '
            'last_message_content, last_message_timestamp, owner_pubkey, '
            'is_read, is_dismissed, last_read_timestamp) '
            'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
            [
              id,
              '["$owner","${'b' * 64}"]',
              100,
              'Keep me',
              latest,
              owner,
              read,
              dismissed,
              cursor,
            ],
          );
        }
        for (final (markerOwner, boundary, knownIds) in [
          (owner, 200, '["m1"]'),
          (otherOwner, 300, '["m2","m3"]'),
        ]) {
          schema.rawDatabase.execute(
            'INSERT INTO conversation_dismissals '
            '(conversation_id, owner_pubkey, boundary_timestamp, '
            'known_message_ids) VALUES (?, ?, ?, ?)',
            [dismissedId, markerOwner, boundary, knownIds],
          );
        }
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 26);

        final sound = (await db.soundRequestStateDao.readAccount(owner)).single;
        expect(sound.recordKey, 'pending');
        expect(sound.value, '{"status":"pending"}');
        final dismissed = (await db.conversationsDao.getConversation(
          dismissedId,
          ownerPubkey: owner,
        ))!;
        expect(dismissed.isDismissed, isTrue);
        expect(dismissed.isRead, isTrue);
        expect(dismissed.lastReadTimestamp, 200);
        expect(dismissed.lastMessageCreatedAt, isNull);
        expect(dismissed.retainedMessageIds, isNull);
        final open = (await db.conversationsDao.getConversation(
          openId,
          ownerPubkey: owner,
        ))!;
        expect(open.isDismissed, isFalse);
        expect(open.isRead, isFalse);
        expect(open.lastReadTimestamp, 150);
        expect(open.lastMessageTimestamp, 180);
        final markers = await db
            .customSelect(
              'SELECT owner_pubkey, boundary_timestamp, known_message_ids '
              'FROM conversation_dismissals ORDER BY owner_pubkey',
            )
            .get();
        expect(
          markers.map(
            (r) => (
              r.read<String>('owner_pubkey'),
              r.read<int>('boundary_timestamp'),
              r.read<String>('known_message_ids'),
            ),
          ),
          [(owner, 200, '["m1"]'), (otherOwner, 300, '["m2","m3"]')],
        );

        await upgradeForCurrentConversationWrites(schema.newConnection());
        await db.conversationsDao.upsertConversation(
          id: openId,
          participantPubkeys: '["$owner","${'b' * 64}"]',
          isGroup: false,
          createdAt: 100,
          lastMessageTimestamp: 190,
          lastMessageCreatedAt: 195,
          isRead: false,
          ownerPubkey: owner,
        );
        final written = (await db.conversationsDao.getConversation(
          openId,
          ownerPubkey: owner,
        ))!;
        expect(written.lastMessageCreatedAt, 195);
        final retainedIds = '["${'f' * 64}"]';
        await db.customStatement(
          'UPDATE conversations SET retained_message_ids = ? '
          'WHERE id = ? AND owner_pubkey = ?',
          [retainedIds, openId, owner],
        );
        expect(
          (await db.conversationsDao.getConversation(
            openId,
            ownerPubkey: owner,
          ))!.retainedMessageIds,
          retainedIds,
        );
      },
    );

    test('v25 repairs a missing dismissal store during its upgrade', () async {
      final schema = await verifier.schemaAt(25);
      final owner = 'a' * 64;
      final conversationId = 'c' * 64;
      schema.rawDatabase.execute(
        'INSERT INTO conversations (id, participant_pubkeys, created_at, '
        'last_message_timestamp, owner_pubkey, is_read, is_dismissed) '
        'VALUES (?, ?, ?, ?, ?, ?, ?)',
        [conversationId, '["$owner"]', 100, 200, owner, 1, 1],
      );
      schema.rawDatabase.execute('DROP TABLE conversation_dismissals');
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 26);

      final marker = await db.select(db.conversationDismissals).getSingle();
      expect(marker.ownerPubkey, owner);
      expect(marker.conversationId, conversationId);
      expect(marker.boundaryTimestamp, 200);
      expect(
        (await db.conversationsDao.getConversation(
          conversationId,
          ownerPubkey: owner,
        ))!.isDismissed,
        isTrue,
      );
    });

    test('v23 gains account-scoped sound request workflow state', () async {
      final schema = await verifier.schemaAt(23);
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 24);
      await db.soundRequestStateDao.writeAccount('a' * 64, {
        'jobs': {'pending': '{}'},
      });
      expect(await db.soundRequestStateDao.readAccount('a' * 64), hasLength(1));
    });

    test(
      'v24 sound requests and conversations survive the v25 upgrade',
      () async {
        final schema = await verifier.schemaAt(24);
        final owner = 'a' * 64;
        final conversationId = 'c' * 64;
        schema.rawDatabase.execute(
          'INSERT INTO sound_request_states '
          '(owner_pubkey, section, record_key, value) VALUES (?, ?, ?, ?)',
          [owner, 'jobs', 'pending', '{"status":"pending"}'],
        );
        schema.rawDatabase.execute(
          'INSERT INTO conversations (id, participant_pubkeys, created_at, '
          'last_message_content, owner_pubkey, is_read) VALUES (?, ?, ?, ?, ?, ?)',
          [
            conversationId,
            '["$owner","${'b' * 64}"]',
            100,
            'Keep me',
            owner,
            0,
          ],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);

        await verifier.migrateAndValidate(db, 25);

        final sound = (await db.soundRequestStateDao.readAccount(owner)).single;
        expect(sound.section, 'jobs');
        expect(sound.recordKey, 'pending');
        expect(sound.value, '{"status":"pending"}');
        final row = (await db.conversationsDao.getConversation(
          conversationId,
          ownerPubkey: owner,
        ))!;
        expect(row.isDismissed, isFalse);
        expect(row.isRead, isFalse);
        expect(row.lastMessageContent, 'Keep me');
        await db.conversationsDao.setDismissed(
          conversationId,
          ownerPubkey: owner,
          dismissed: true,
        );
        expect(
          (await db.conversationsDao.getConversation(
            conversationId,
            ownerPubkey: owner,
          ))!.isDismissed,
          isTrue,
        );
      },
    );

    for (final hasIndependentMarkers in [false, true]) {
      test(
        'dismissal preview v24 keeps saved state with independent markers '
        '$hasIndependentMarkers and gains sound requests',
        () async {
          final schema = await verifier.schemaAt(24);
          final owner = 'a' * 64;
          final conversationId = 'c' * 64;
          // The unpublished dismissal preview used v24 before sound requests
          // reserved that version on main. Exercise that competing shape.
          schema.rawDatabase.execute('DROP TABLE sound_request_states');
          schema.rawDatabase.execute(
            'ALTER TABLE conversations ADD COLUMN is_dismissed INTEGER '
            'NOT NULL DEFAULT 0 CHECK (is_dismissed IN (0, 1))',
          );
          schema.rawDatabase.execute(
            'INSERT INTO conversations (id, participant_pubkeys, created_at, '
            'last_message_timestamp, owner_pubkey, is_read, is_dismissed) '
            'VALUES (?, ?, ?, ?, ?, ?, ?)',
            [conversationId, '["$owner"]', 100, 100, owner, 1, 1],
          );
          if (hasIndependentMarkers) {
            schema.rawDatabase.execute(
              'CREATE TABLE conversation_dismissals ('
              'conversation_id TEXT NOT NULL, owner_pubkey TEXT NOT NULL, '
              'boundary_timestamp INTEGER NOT NULL, '
              "known_message_ids TEXT NOT NULL DEFAULT '[]', "
              'PRIMARY KEY (conversation_id, owner_pubkey))',
            );
            schema.rawDatabase.execute(
              'INSERT INTO conversation_dismissals '
              '(conversation_id, owner_pubkey, boundary_timestamp, '
              'known_message_ids) VALUES (?, ?, ?, ?)',
              [conversationId, owner, 100, '["${'d' * 64}"]'],
            );
          } else {
            // A visible legacy message can still be unowned even after its
            // conversation has an owner. Its replay id must survive upgrade.
            for (final entry in {'d': '', 'e': 'b' * 64}.entries) {
              schema.rawDatabase.execute(
                'INSERT INTO direct_messages (id, conversation_id, '
                'sender_pubkey, content, created_at, gift_wrap_id, owner_pubkey) '
                'VALUES (?, ?, ?, ?, ?, ?, ?)',
                [
                  entry.key * 64,
                  conversationId,
                  'b' * 64,
                  'Legacy',
                  100,
                  entry.key * 64,
                  entry.value,
                ],
              );
            }
          }
          final db = AppDatabase(schema.newConnection());
          addTearDown(db.close);

          await verifier.migrateAndValidate(db, 26);

          final marker = await db
              .customSelect(
                'SELECT * FROM conversation_dismissals',
              )
              .getSingle();
          expect(marker.read<String>('conversation_id'), conversationId);
          expect(marker.read<int>('boundary_timestamp'), 100);
          expect(
            marker.read<String>('known_message_ids'),
            '["${'d' * 64}"]',
          );
          expect(
            (await db.conversationsDao.getConversation(
              conversationId,
              ownerPubkey: owner,
            ))!.isDismissed,
            isTrue,
          );
          if (!hasIndependentMarkers) {
            await db.directMessagesDao.clearForAccountSwitch(owner);
            await db.conversationsDao.clearForAccountSwitch(owner);
            await db.directMessagesDao.insertMessage(
              id: 'd' * 64,
              conversationId: conversationId,
              senderPubkey: 'b' * 64,
              content: 'Legacy',
              createdAt: 100,
              giftWrapId: 'f' * 64,
              ownerPubkey: owner,
            );
            await upgradeForCurrentConversationWrites(schema.newConnection());
            await db.conversationsDao.upsertConversation(
              id: conversationId,
              participantPubkeys: '["$owner"]',
              isGroup: false,
              createdAt: 100,
              lastMessageTimestamp: 100,
              ownerPubkey: owner,
            );
            expect(
              (await db.conversationsDao.getConversation(
                conversationId,
                ownerPubkey: owner,
              ))!.isDismissed,
              isTrue,
            );
          }
          await db.soundRequestStateDao.writeAccount(owner, {
            'jobs': {'pending': '{}'},
          });
          expect(
            await db.soundRequestStateDao.readAccount(owner),
            hasLength(1),
          );
        },
      );
    }

    test(
      'v22 migrates to v23 with writable account-scoped chat storage',
      () async {
        final schema = await verifier.schemaAt(22);
        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 23);
        await db.concordStoreDao.put(
          account: 'a' * 64,
          scope: 'relay/channel',
          key: 'wrap',
          value: 'ciphertext',
        );
        expect(
          await db.concordStoreDao.get(
            account: 'a' * 64,
            scope: 'relay/channel',
            key: 'wrap',
          ),
          'ciphertext',
        );
        await db.close();
      },
    );

    test(
      'a chat preview v22 database keeps its outbox and gains DM environment',
      () async {
        // Preview v22 added Concord storage before main used v22 for the
        // DM environment column. Reproduce that released preview shape.
        final schema = await verifier.schemaAt(21);
        schema.rawDatabase.execute(
          'CREATE TABLE concord_store_entries ('
          'account TEXT NOT NULL, scope TEXT NOT NULL, '
          '"key" TEXT NOT NULL, value TEXT NOT NULL, '
          'PRIMARY KEY (account, scope, "key"))',
        );
        schema.rawDatabase.execute('PRAGMA user_version = 22');
        schema.rawDatabase.execute(
          'INSERT INTO concord_store_entries '
          '(account, scope, key, value) VALUES (?, ?, ?, ?)',
          ['a' * 64, 'relay/channel', 'pending', 'sealed outbox'],
        );
        schema.rawDatabase.execute(
          'INSERT INTO outgoing_dms '
          '(id, conversation_id, recipient_pubkey, content, created_at, '
          'rumor_event_json, recipient_wrap_status, self_wrap_status, '
          'queued_at, owner_pubkey) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'preview-queued-dm',
            'conversation',
            'b' * 64,
            'held offline',
            1700000000,
            '{}',
            'failed',
            'sent',
            1700000000,
            'a' * 64,
          ],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);
        await verifier.migrateAndValidate(db, 25);
        expect(
          await db.concordStoreDao.get(
            account: 'a' * 64,
            scope: 'relay/channel',
            key: 'pending',
          ),
          'sealed outbox',
        );
        // Reopen at the current schema before using the current outbox mapper.
        await db.close();
        final current = AppDatabase(schema.newConnection());
        addTearDown(current.close);
        await verifier.migrateAndValidate(current, current.schemaVersion);
        final retryable = await current.outgoingDmsDao.getRetryableForOwner(
          ownerPubkey: 'a' * 64,
          maxRetries: 3,
          environment: 'staging',
        );
        expect(retryable.map((dm) => dm.id), ['preview-queued-dm']);
        expect(retryable.single.environment, isNull);
      },
    );

    test(
      'v23 requests remain active with messages intact after upgrade',
      () async {
        final schema = await verifier.schemaAt(23);
        schema.rawDatabase.execute(
          'INSERT INTO conversations (id, participant_pubkeys, created_at, '
          'last_message_content, owner_pubkey, is_read) VALUES (?, ?, ?, ?, ?, ?)',
          [
            'a' * 64,
            '["${'b' * 64}","${'c' * 64}"]',
            100,
            'Keep me',
            'b' * 64,
            0,
          ],
        );
        final db = AppDatabase(schema.newConnection());
        addTearDown(db.close);
        await verifier.migrateAndValidate(db, 25);
        final row = (await db.conversationsDao.getConversation(
          'a' * 64,
          ownerPubkey: 'b' * 64,
        ))!;
        expect(row.isDismissed, isFalse);
        expect(row.isRead, isFalse);
        expect(row.lastMessageContent, 'Keep me');
      },
    );

    for (final version in [26, 27, 28]) {
      test(
        'canonical v$version schema validates after upgrading to v28',
        () async {
          final schema = await verifier.schemaAt(version);
          final db = AppDatabase(schema.newConnection());
          addTearDown(db.close);
          await verifier.migrateAndValidate(db, 28);
        },
      );
    }

    test('v14 creates personal_events on a v12 database', () async {
      final schema = await verifier.schemaAt(12);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 14);

      final rows = await db
          .customSelect(
            "SELECT name FROM sqlite_master "
            "WHERE type = 'table' AND name = 'personal_events'",
          )
          .get();
      expect(rows, hasLength(1));
      await db.close();
    });

    test(
      'a v11 database keeps its rows across the v14 upgrade',
      () async {
        // personal_events is a new table, so nothing is migrated into it. The
        // point of the check is that adding it does not disturb existing data.
        await verifier.testWithDataIntegrity(
          oldVersion: 11,
          newVersion: 14,
          createOld: v11.DatabaseAtV11.new,
          createNew: v14.DatabaseAtV14.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) => batch.insert(
            oldDb.directMessages,
            v11.DirectMessagesCompanion.insert(
              id: 'c' * 64,
              conversationId: 'd' * 64,
              senderPubkey: 'a' * 64,
              content: 'a message that predates personal_events',
              createdAt: 1700000000,
              giftWrapId: 'b' * 64,
            ),
          ),
          validateItems: (newDb) async {
            final row = await newDb.select(newDb.directMessages).getSingle();
            expect(row.content, 'a message that predates personal_events');
            final personal = await newDb.select(newDb.personalEvents).get();
            expect(personal, isEmpty);
          },
        );
      },
    );

    test('v14 -> v15 creates pending_reports and it is writable', () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 14,
        newVersion: 15,
        createOld: v14.DatabaseAtV14.new,
        createNew: v15.DatabaseAtV15.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {},
        validateItems: (newDb) async {
          // The new table exists and accepts a row after the migration.
          await newDb.customStatement(
            "INSERT INTO pending_reports (report_id, user_pubkey, event_json, "
            "zendesk_payload, relay_status, zendesk_status, created_at) "
            "VALUES ('r1', 'a', '{}', '{}', 'pending', 'pending', 1700000000)",
          );
          final rows = await newDb
              .customSelect('SELECT COUNT(*) AS c FROM pending_reports')
              .getSingle();
          expect(rows.data['c'], 1);
        },
      );
    });

    test(
      'v15 -> v16 creates saved_caption_styles with its owner index',
      () async {
        await verifier.testWithDataIntegrity(
          oldVersion: 15,
          newVersion: 16,
          createOld: v15.DatabaseAtV15.new,
          createNew: v16.DatabaseAtV16.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) {
            // The step is additive, so seed a v15 row and require it back:
            // without this the test pins the new table and index while a
            // future destructive edit to the same step goes unnoticed.
            batch.insert(
              oldDb.clipCategories,
              v15.ClipCategoriesCompanion.insert(
                id: 'kept-across-v16',
                name: 'Existing category',
                createdAt: 1700000000,
              ),
            );
          },
          validateItems: (newDb) async {
            final kept = await newDb
                .customSelect(
                  "SELECT COUNT(*) AS c FROM clip_categories "
                  "WHERE id = 'kept-across-v16'",
                )
                .getSingle();
            expect(kept.data['c'], 1);

            // The new table exists and accepts a row after the migration.
            await newDb.customStatement(
              "INSERT INTO saved_caption_styles (id, name, style, order_index, "
              "created_at, owner_pubkey) "
              "VALUES ('s1', 'Intro', '{}', 0, 1700000000, 'a')",
            );
            final rows = await newDb
                .customSelect('SELECT COUNT(*) AS c FROM saved_caption_styles')
                .getSingle();
            expect(rows.data['c'], 1);

            // `createTable` does not emit `@TableIndex.sql` indexes, so the
            // upgrade step creates the owner index by hand; a fresh install
            // gets it from `createAll`. Both must agree.
            final indexes = await newDb
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'index' "
                  "AND tbl_name = 'saved_caption_styles'",
                )
                .get();
            expect(
              [for (final row in indexes) row.data['name']],
              contains('idx_saved_caption_style_owner_pubkey'),
            );
          },
        );
      },
    );

    test(
      'v16 -> v17 creates saved_title_styles with its owner index',
      () async {
        await verifier.testWithDataIntegrity(
          oldVersion: 16,
          newVersion: 17,
          createOld: v16.DatabaseAtV16.new,
          createNew: v17.DatabaseAtV17.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) {
            // The step is additive, so seed a v16 row and require it back —
            // the caption twin this table mirrors, so a destructive edit to
            // either step is caught here.
            batch.insert(
              oldDb.savedCaptionStyles,
              v16.SavedCaptionStylesCompanion.insert(
                id: 'kept-across-v17',
                name: 'Existing caption style',
                style: '{}',
                createdAt: 1700000000,
              ),
            );
          },
          validateItems: (newDb) async {
            final kept = await newDb
                .customSelect(
                  "SELECT COUNT(*) AS c FROM saved_caption_styles "
                  "WHERE id = 'kept-across-v17'",
                )
                .getSingle();
            expect(kept.data['c'], 1);

            // The new table exists and accepts a row after the migration.
            await newDb.customStatement(
              "INSERT INTO saved_title_styles (id, name, style, order_index, "
              "created_at, owner_pubkey) "
              "VALUES ('t1', 'Intro', '{}', 0, 1700000000, 'a')",
            );
            final rows = await newDb
                .customSelect('SELECT COUNT(*) AS c FROM saved_title_styles')
                .getSingle();
            expect(rows.data['c'], 1);

            // The upgrade step creates the owner index by hand; a fresh
            // install gets it from `createAll`. Both must agree.
            final indexes = await newDb
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'index' "
                  "AND tbl_name = 'saved_title_styles'",
                )
                .get();
            expect(
              [for (final row in indexes) row.data['name']],
              contains('idx_saved_title_style_owner_pubkey'),
            );
          },
        );
      },
    );

    test(
      'v17 -> v18 creates scheduled_posts with its owner/status index',
      () async {
        await verifier.testWithDataIntegrity(
          oldVersion: 17,
          newVersion: 18,
          createOld: v17.DatabaseAtV17.new,
          createNew: v18.DatabaseAtV18.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) {
            // The step is additive, so seed a v17 row and require it back.
            batch.insert(
              oldDb.savedTitleStyles,
              v17.SavedTitleStylesCompanion.insert(
                id: 'kept-across-v18',
                name: 'Existing title style',
                style: '{}',
                createdAt: 1700000000,
              ),
            );
          },
          validateItems: (newDb) async {
            final kept = await newDb
                .customSelect(
                  "SELECT COUNT(*) AS c FROM saved_title_styles "
                  "WHERE id = 'kept-across-v18'",
                )
                .getSingle();
            expect(kept.data['c'], 1);

            // The new table exists and accepts a row after the migration.
            await newDb.customStatement(
              "INSERT INTO scheduled_posts (event_id, owner_pubkey, draft_id, "
              "kind, signed_event_json, publish_at, status, created_at) "
              "VALUES ('e1', 'a', 'd1', 34236, '{}', 1800000000, "
              "'pendingSubmit', 1700000000)",
            );
            final rows = await newDb
                .customSelect('SELECT COUNT(*) AS c FROM scheduled_posts')
                .getSingle();
            expect(rows.data['c'], 1);

            // The upgrade step creates the index by hand; a fresh install
            // gets it from `createAll`. Both must agree.
            final indexes = await newDb
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'index' "
                  "AND tbl_name = 'scheduled_posts'",
                )
                .get();
            expect(
              [for (final row in indexes) row.data['name']],
              contains('idx_scheduled_posts_owner_status'),
            );
          },
        );
      },
    );

    test(
      'v18 -> v19 drops hashtag_stats and its index',
      () async {
        await verifier.testWithDataIntegrity(
          oldVersion: 18,
          newVersion: 19,
          createOld: v18.DatabaseAtV18.new,
          createNew: v19.DatabaseAtV19.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) {
            // hashtag_stats never had a production writer (#9582); seed a
            // row anyway so this proves the migration drops the table
            // rather than merely finding it already empty.
            batch.insert(
              oldDb.hashtagStats,
              v18.HashtagStatsCompanion.insert(
                hashtag: 'flutter',
                cachedAt: 1700000000,
              ),
            );
            // Unrelated survivor: proves the drop doesn't collaterally
            // damage other tables, mirroring the v17 -> v18 test above.
            batch.insert(
              oldDb.savedTitleStyles,
              v18.SavedTitleStylesCompanion.insert(
                id: 'kept-across-v19',
                name: 'Existing title style',
                style: '{}',
                createdAt: 1700000000,
              ),
            );
          },
          validateItems: (newDb) async {
            final droppedTable = await newDb
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'table' "
                  "AND name = 'hashtag_stats'",
                )
                .get();
            expect(droppedTable, isEmpty);

            final droppedIndex = await newDb
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'index' "
                  "AND name = 'idx_hashtag_video_count'",
                )
                .get();
            expect(droppedIndex, isEmpty);

            final kept = await newDb
                .customSelect(
                  "SELECT COUNT(*) AS c FROM saved_title_styles "
                  "WHERE id = 'kept-across-v19'",
                )
                .getSingle();
            expect(kept.data['c'], 1);
          },
        );
      },
    );

    test(
      'a v10 direct message arrives at v11 with no twin already absorbed',
      () async {
        // twin_collapsed defaults to false for historical rows. Defaulting the
        // other way would let a genuine duplicate through on every row that
        // predates the column, which is the bug this column exists to stop.
        // See #8211.
        await verifier.testWithDataIntegrity(
          oldVersion: 10,
          newVersion: 14,
          createOld: v10.DatabaseAtV10.new,
          createNew: v14.DatabaseAtV14.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) => batch.insert(
            oldDb.directMessages,
            v10.DirectMessagesCompanion.insert(
              id: 'e' * 64,
              conversationId: 'f' * 64,
              senderPubkey: 'a' * 64,
              content: 'a message that predates the twin marker',
              createdAt: 1700000000,
              giftWrapId: 'b' * 64,
            ),
          ),
          validateItems: (newDb) async {
            final row = await newDb.select(newDb.directMessages).getSingle();
            expect(row.content, 'a message that predates the twin marker');
            expect(row.twinCollapsed, 0);
          },
        );
      },
    );

    test(
      'a v9 direct message survives the upgrade with no pending deletion',
      () async {
        // The v10 columns are additive and nullable: an existing message must
        // arrive at current carrying no deletion, so the retry sweep does not pick
        // up every historical row as work. See #8165.
        await verifier.testWithDataIntegrity(
          oldVersion: 9,
          newVersion: 14,
          createOld: v9.DatabaseAtV9.new,
          createNew: v14.DatabaseAtV14.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) => batch.insert(
            oldDb.directMessages,
            v9.DirectMessagesCompanion.insert(
              id: 'a' * 64,
              conversationId: 'b' * 64,
              senderPubkey: 'c' * 64,
              content: 'a message that predates the deletion columns',
              createdAt: 1700000000,
              giftWrapId: 'd' * 64,
            ),
          ),
          validateItems: (newDb) async {
            final row = await newDb.select(newDb.directMessages).getSingle();
            expect(row.content, 'a message that predates the deletion columns');
            expect(row.deletionRumorJson, isNull);
            expect(row.deletionPublishStatus, isNull);
          },
        );
      },
    );

    test('v8 schema migrates to v28', () async {
      final schema = await verifier.schemaAt(8);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 28);
      const conversationId =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const ownerPubkey =
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb'
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
      await db.removedConversationsDao.record(
        conversationId: conversationId,
        ownerPubkey: ownerPubkey,
        removedAt: 1700000000,
      );
      expect(
        await db.removedConversationsDao.removedAtFor(
          conversationId: conversationId,
          ownerPubkey: ownerPubkey,
        ),
        1700000000,
      );
      await db.close();
    });

    test('v7 schema migrates to v28', () async {
      final schema = await verifier.schemaAt(7);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 28);
      await db.close();
    });

    test('v6 schema migrates to v28', () async {
      final schema = await verifier.schemaAt(6);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 28);
      await db.close();
    });

    test('v5 schema migrates to v28', () async {
      final schema = await verifier.schemaAt(5);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 28);
      await db.close();
    });

    test('v3 schema migrates to v28', () async {
      final schema = await verifier.schemaAt(3);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 28);
      await db.close();
    });

    test('v2 schema migrates to v28', () async {
      final schema = await verifier.schemaAt(2);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 28);
      await db.close();
    });

    test('legacy v1 schema migrates to v28', () async {
      final schema = await verifier.schemaAt(1);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 28);
      await db.close();
    });

    test(
      'a v19 queued reaction survives the upgrade with no stored recipients',
      () async {
        // #7880. `recipient_pubkeys` is additive and nullable: a reaction an
        // older build queued must arrive intact, and NULL is what tells the
        // repository it still has to establish who the reaction is for.
        final schema = await verifier.schemaAt(19);
        schema.rawDatabase.execute(
          'INSERT INTO dm_message_reactions '
          '(id, conversation_id, target_message_id, target_message_author, '
          'reactor_pubkey, emoji, created_at, owner_pubkey, rumor_event_json, '
          'publish_status) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'a' * 64,
            'b' * 64,
            'c' * 64,
            'd' * 64,
            'e' * 64,
            '🔥',
            1700000000,
            'e' * 64,
            '{"kind":7}',
            'failed',
          ],
        );

        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 20);

        final row = await db
            .customSelect(
              'SELECT publish_status, rumor_event_json, recipient_pubkeys '
              'FROM dm_message_reactions',
            )
            .getSingle();
        expect(row.read<String>('publish_status'), equals('failed'));
        expect(row.read<String?>('rumor_event_json'), equals('{"kind":7}'));
        expect(row.read<String?>('recipient_pubkeys'), isNull);
        await db.close();
      },
    );

    test(
      'a v20 database gains removed_message_ids and keeps its tombstones',
      () async {
        // #8179. `removed_message_ids` is a new table, so nothing migrates
        // into it. The upgrade must leave the existing removal tombstone
        // alone and hand back a table that works.
        const conversationId =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        const ownerPubkey =
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
        const rumorId =
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
        final schema = await verifier.schemaAt(20);
        schema.rawDatabase.execute(
          'INSERT INTO removed_conversations '
          '(conversation_id, owner_pubkey, removed_at) VALUES (?, ?, ?)',
          [conversationId, ownerPubkey, 1700000000],
        );

        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 21);

        expect(
          await db.removedConversationsDao.removedAtFor(
            conversationId: conversationId,
            ownerPubkey: ownerPubkey,
          ),
          1700000000,
        );
        final inserted = await db.directMessagesDao.insertMessage(
          id: rumorId,
          conversationId: conversationId,
          senderPubkey: ownerPubkey,
          content: 'written after the upgrade',
          createdAt: 1700000001,
          giftWrapId: 'dddddddddddddddddddddddddddddddd',
          ownerPubkey: ownerPubkey,
        );
        expect(inserted, isTrue);
        await db.removedMessageIdsDao.captureForConversations(
          conversationIds: [conversationId],
          ownerPubkey: ownerPubkey,
          removedAt: 1700000002,
        );
        expect(
          await db.removedMessageIdsDao.contains(
            rumorId: rumorId,
            ownerPubkey: ownerPubkey,
          ),
          isTrue,
        );
        await db.close();
      },
    );

    test(
      'a v21 database gains outgoing_dms.environment, and a DM it queued '
      'still retries in any environment',
      () async {
        // #10148. A row queued before v22 records no environment, so the
        // retry service must keep finding it wherever it runs.
        const ownerPubkey =
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
        final schema = await verifier.schemaAt(21);
        schema.rawDatabase.execute(
          'INSERT INTO outgoing_dms '
          '(id, conversation_id, recipient_pubkey, content, created_at, '
          'rumor_event_json, recipient_wrap_status, self_wrap_status, '
          'queued_at, owner_pubkey) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            'queued-before-v22',
            'conversation',
            'recipient',
            'held while offline',
            1700000000,
            '{}',
            'failed',
            'sent',
            1700000000,
            ownerPubkey,
          ],
        );

        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 25);

        // Reopen at the current schema before using the current outbox mapper.
        await db.close();
        final current = AppDatabase(schema.newConnection());
        addTearDown(current.close);
        await verifier.migrateAndValidate(current, current.schemaVersion);
        final retryable = await current.outgoingDmsDao.getRetryableForOwner(
          ownerPubkey: ownerPubkey,
          maxRetries: 3,
          environment: 'staging',
        );
        expect(retryable.map((dm) => dm.id), equals(['queued-before-v22']));
        expect(retryable.single.environment, isNull);
        await db.close();
      },
    );

    test('migrates v2 profile statistic follower timestamps', () async {
      final schema = await verifier.schemaAt(2);
      final cachedAt =
          DateTime.now()
              .subtract(const Duration(hours: 10))
              .millisecondsSinceEpoch ~/
          1000;

      schema.rawDatabase.execute(
        'INSERT INTO profile_statistics '
        '(pubkey, video_count, follower_count, following_count, total_views, '
        'total_likes, cached_at) '
        'VALUES (?, NULL, ?, ?, NULL, NULL, ?)',
        ['withcounts', 12, 7, cachedAt],
      );
      schema.rawDatabase.execute(
        'INSERT INTO profile_statistics '
        '(pubkey, video_count, follower_count, following_count, total_views, '
        'total_likes, cached_at) '
        'VALUES (?, NULL, NULL, NULL, NULL, NULL, ?)',
        ['withoutcounts', cachedAt],
      );

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 20);

      final rows = await db
          .customSelect(
            'SELECT pubkey, follower_counts_updated_at '
            'FROM profile_statistics ORDER BY pubkey',
          )
          .get();
      final byPubkey = {
        for (final row in rows) row.read<String>('pubkey'): row,
      };

      expect(
        byPubkey['withcounts']!.read<int?>('follower_counts_updated_at'),
        cachedAt,
      );
      // Startup cleanup keeps a 10-hour-old row (30-day retention), so the
      // row is still here and the migration left it unstamped.
      expect(byPubkey.containsKey('withoutcounts'), isTrue);
      expect(
        byPubkey['withoutcounts']!.read<int?>('follower_counts_updated_at'),
        isNull,
      );
      await db.close();
    });

    test('v2 identity_events rows survive the upgrade unstamped', () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 2,
        newVersion: 14,
        createOld: v2.DatabaseAtV2.new,
        createNew: v14.DatabaseAtV14.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) => batch.insert(
          oldDb.identityEvents,
          v2.IdentityEventsData(
            pubkey: 'a' * 64,
            tagsJson: '[["i","github:alice","proof-a"]]',
            sourceKind: 10011,
          ),
        ),
        validateItems: (newDb) async {
          final row = await newDb.select(newDb.identityEvents).getSingle();
          expect(row.tagsJson, '[["i","github:alice","proof-a"]]');
          expect(row.sourceKind, 10011);
          // Nothing knows which event a pre-upgrade row came from, so it
          // stays out of the staleness comparison until the next read
          // stamps it.
          expect(row.sourceCreatedAt, null);
          expect(row.sourceEventId, null);
        },
      );
    });

    test(
      'v2 clips survive the migration uncategorized and unarchived',
      () async {
        final schema = await verifier.schemaAt(2);
        schema.rawDatabase.execute(
          'INSERT INTO clips (id, duration_ms, recorded_at, data) '
          'VALUES (?, ?, ?, ?)',
          ['clip-1', 3000, 1700000000, '{}'],
        );

        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 20);

        final migrated = await db.clipsDao.getClipById('clip-1');
        expect(migrated?.id, 'clip-1');
        expect(migrated?.categoryId, null);
        expect(migrated?.archivedAt, null);
        await db.close();
      },
    );

    test(
      'v3 clips survive the migration uncategorized and unarchived',
      () async {
        final schema = await verifier.schemaAt(3);
        schema.rawDatabase.execute(
          'INSERT INTO clips (id, duration_ms, recorded_at, data) '
          'VALUES (?, ?, ?, ?)',
          ['clip-1', 3000, 1700000000, '{}'],
        );

        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 20);

        final migrated = await db.clipsDao.getClipById('clip-1');
        expect(migrated?.id, 'clip-1');
        expect(migrated?.categoryId, null);
        expect(migrated?.archivedAt, null);
        await db.close();
      },
    );

    test('v6 copies a distinct pre-v5 vine id into the d-tag column', () async {
      await verifier.testWithDataIntegrity(
        oldVersion: 3,
        newVersion: 14,
        createOld: v3.DatabaseAtV3.new,
        createNew: v14.DatabaseAtV14.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch
            ..insert(
              oldDb.pendingViewEvents,
              v3.PendingViewEventsCompanion.insert(
                id: 'queued-with-d-tag',
                videoId: 'b' * 64,
                videoPubkey: 'c' * 64,
                videoVineId: const Value('the-d-tag'),
                userPubkey: 'd' * 64,
                watchDurationMs: 4200,
                trafficSource: 'feed',
                status: 'pending',
                createdAt:
                    DateTime.utc(2026, 8, 12).millisecondsSinceEpoch ~/ 1000,
              ),
            )
            ..insert(
              oldDb.pendingViewEvents,
              v3.PendingViewEventsCompanion.insert(
                id: 'queued-event-id-fallback',
                videoId: 'e' * 64,
                videoPubkey: 'c' * 64,
                videoVineId: Value('e' * 64),
                userPubkey: 'd' * 64,
                watchDurationMs: 2500,
                trafficSource: 'feed',
                status: 'pending',
                createdAt:
                    DateTime.utc(2026, 8, 12).millisecondsSinceEpoch ~/ 1000,
              ),
            );
        },
        validateItems: (newDb) async {
          final rows = await newDb.select(newDb.pendingViewEvents).get();
          expect(rows, hasLength(2));
          final byId = {for (final row in rows) row.id: row};
          expect(byId['queued-with-d-tag']!.videoAddressableDTag, 'the-d-tag');
          expect(byId['queued-event-id-fallback']!.videoAddressableDTag, null);
        },
      );
    });

    test(
      'v13 queued view rows arrive at v14 with no recording version',
      () async {
        // A pre-v14 row cannot say which build recorded it, and the build that
        // replays it is by construction a later one, so the replay omits the
        // version tag rather than guessing. See #9077.
        await verifier.testWithDataIntegrity(
          oldVersion: 13,
          newVersion: 14,
          createOld: v13.DatabaseAtV13.new,
          createNew: v14.DatabaseAtV14.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) => batch.insert(
            oldDb.pendingViewEvents,
            v13.PendingViewEventsCompanion.insert(
              id: 'queued-before-v14',
              videoId: 'b' * 64,
              videoPubkey: 'c' * 64,
              videoAddressableDTag: const Value('the-d-tag'),
              userPubkey: 'd' * 64,
              watchDurationMs: 4200,
              phase: const Value('end'),
              trafficSource: 'feed',
              status: 'pending',
              createdAt:
                  DateTime.utc(2026, 9, 12).millisecondsSinceEpoch ~/ 1000,
            ),
          ),
          validateItems: (newDb) async {
            final row = await newDb.select(newDb.pendingViewEvents).getSingle();
            expect(row.phase, 'end');
            expect(row.videoAddressableDTag, 'the-d-tag');
            expect(row.appVersion, isNull);

            // And a row queued by the upgraded build records its version.
            await newDb
                .into(newDb.pendingViewEvents)
                .insert(
                  v14.PendingViewEventsCompanion.insert(
                    id: 'queued-at-v14',
                    videoId: 'b' * 64,
                    videoPubkey: 'c' * 64,
                    userPubkey: 'd' * 64,
                    watchDurationMs: 0,
                    phase: const Value('start'),
                    appVersion: const Value('1.0.24'),
                    trafficSource: 'feed',
                    status: 'pending',
                    createdAt: 1789000000,
                  ),
                );
            final versioned = await (newDb.select(
              newDb.pendingViewEvents,
            )..where((t) => t.id.equals('queued-at-v14'))).getSingle();
            expect(versioned.appVersion, '1.0.24');
          },
        );
      },
    );

    test('v7 queued view rows gain a NULL phase at v8', () async {
      final schema = await verifier.schemaAt(7);
      schema.rawDatabase.execute(
        'INSERT INTO pending_view_events '
        '(id, video_id, video_pubkey, user_pubkey, watch_duration_ms, '
        'traffic_source, status, created_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'legacy-row',
          'b' * 64,
          'c' * 64,
          'd' * 64,
          4200,
          'feed',
          'pending',
          1786483200,
        ],
      );

      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 20);

      final row = await db
          .customSelect(
            'SELECT phase FROM pending_view_events WHERE id = ?',
            variables: [Variable.withString('legacy-row')],
          )
          .getSingle();
      // Pre-phase rows must stay NULL: the replay path publishes them without
      // a phase tag so the relay still counts their view.
      expect(row.read<String?>('phase'), isNull);

      // And post-upgrade rows can carry the two-phase marker.
      await db.customStatement(
        'INSERT INTO pending_view_events '
        '(id, video_id, video_pubkey, user_pubkey, watch_duration_ms, '
        'traffic_source, status, created_at, phase) '
        "VALUES ('start-row', '${'b' * 64}', '${'c' * 64}', '${'d' * 64}', "
        "0, 'feed', 'pending', 1786483201, 'start')",
      );
      final phased = await db
          .customSelect(
            'SELECT phase FROM pending_view_events WHERE id = ?',
            variables: [Variable.withString('start-row')],
          )
          .getSingle();
      expect(phased.read<String?>('phase'), 'start');
      await db.close();
    });

    test(
      'v5 restores the follower column on an original-v3 database',
      () async {
        final schema = await verifier.schemaAt(3);
        // #6911 redefined v3 in place, so a database cut at the original v3
        // reports user_version 3 without the follower column — and hadUpgrade
        // suppresses the beforeOpen repair during the 3 -> 4 open.
        schema.rawDatabase.execute(
          'ALTER TABLE profile_statistics '
          'DROP COLUMN follower_counts_updated_at',
        );
        final cachedAt =
            DateTime.now()
                .subtract(const Duration(hours: 10))
                .millisecondsSinceEpoch ~/
            1000;
        schema.rawDatabase.execute(
          'INSERT INTO profile_statistics '
          '(pubkey, video_count, follower_count, following_count, total_views, '
          'total_likes, cached_at) '
          'VALUES (?, NULL, ?, ?, NULL, NULL, ?)',
          ['healme', 12, 7, cachedAt],
        );

        final db = AppDatabase(schema.newConnection());
        await verifier.migrateAndValidate(db, 20);

        final row = await db
            .customSelect(
              'SELECT follower_counts_updated_at FROM profile_statistics '
              'WHERE pubkey = ?',
              variables: [Variable.withString('healme')],
            )
            .getSingle();
        expect(row.read<int?>('follower_counts_updated_at'), cachedAt);
        await db.close();
      },
    );

    test('v12 backfills a NULL DM owner to the legacy sentinel and keeps the '
        'row readable', () async {
      // The column becomes NOT NULL because SQLite compares NULLs as
      // distinct inside a unique constraint, so a nullable owner in the key
      // would stop two legacy rows sharing a rumor id from collapsing.
      // `''` is the sentinel the account-switch deletes already used. See
      // #6645.
      await verifier.testWithDataIntegrity(
        oldVersion: 11,
        newVersion: 14,
        createOld: v11.DatabaseAtV11.new,
        createNew: v14.DatabaseAtV14.new,
        openTestedDatabase: AppDatabase.new,
        createItems: (batch, oldDb) {
          batch.insert(
            oldDb.directMessages,
            v11.DirectMessagesCompanion.insert(
              id: 'c' * 64,
              conversationId: 'd' * 64,
              senderPubkey: 'a' * 64,
              content: 'a message that predates owner scoping',
              createdAt: 1700000000,
              giftWrapId: '9' * 64,
            ),
          );
          batch.insert(
            oldDb.conversations,
            v11.ConversationsCompanion.insert(
              id: 'd' * 64,
              participantPubkeys: '["' + 'a' * 64 + '"]',
              createdAt: 1700000000,
            ),
          );
        },
        validateItems: (newDb) async {
          final message = await newDb.select(newDb.directMessages).getSingle();
          expect(message.ownerPubkey, isEmpty);
          final conversation = await newDb
              .select(newDb.conversations)
              .getSingle();
          expect(conversation.ownerPubkey, isEmpty);
        },
      );
    });

    test('v12 keeps the DM indexes the table rebuild drops', () async {
      // SQLite's table rebuild takes the old table's indexes with it, and
      // these are declared outside Drift's own index handling, so the
      // migration has to put them back explicitly.
      const dmIndexes = <String>[
        'idx_dm_conversation_id',
        'idx_dm_conversation_created',
        'idx_dm_gift_wrap_id',
        'idx_dm_sender',
        'idx_dm_owner_pubkey',
        'idx_dm_owner_conversation',
        'idx_conversation_last_message',
        'idx_conversation_is_read',
        'idx_conversation_owner_pubkey',
      ];

      final schema = await verifier.schemaAt(11);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 20);

      final rows = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .get();
      final present = rows.map((row) => row.read<String>('name')).toSet();
      expect(present, containsAll(dmIndexes));
      await db.close();
    });

    test(
      'v12 preserves ledger rows without guessing their processing outcome',
      () async {
        // An unmatched ledger row can be a reaction, deletion, unsupported
        // kind, tombstone-suppressed event, or collapsed protocol twin. The v11
        // schema records no outcome, so v12 must preserve it rather than infer
        // that it represents a stranded message. #6645.
        await verifier.testWithDataIntegrity(
          oldVersion: 11,
          newVersion: 14,
          createOld: v11.DatabaseAtV11.new,
          createNew: v14.DatabaseAtV14.new,
          openTestedDatabase: AppDatabase.new,
          createItems: (batch, oldDb) {
            const oldProcessedAt = 1;
            batch.insert(
              oldDb.directMessages,
              v11.DirectMessagesCompanion.insert(
                id: '1' * 64,
                conversationId: '2' * 64,
                senderPubkey: '3' * 64,
                content: 'persisted',
                createdAt: 1700000000,
                giftWrapId: 'kept' * 16,
              ),
            );
            batch.insert(
              oldDb.processedGiftWraps,
              v11.ProcessedGiftWrapsCompanion.insert(
                giftWrapId: 'kept' * 16,
                processedAt: oldProcessedAt,
                ownerPubkey: Value('a' * 64),
              ),
            );
            batch.insert(
              oldDb.processedGiftWraps,
              v11.ProcessedGiftWrapsCompanion.insert(
                giftWrapId: 'lost' * 16,
                processedAt: oldProcessedAt,
                ownerPubkey: Value('b' * 64),
              ),
            );
          },
          validateItems: (newDb) async {
            final rows = await newDb.select(newDb.processedGiftWraps).get();
            final ledgered = rows.map((row) => row.giftWrapId).toSet();
            expect(
              ledgered,
              containsAll(['kept' * 16, 'lost' * 16]),
              reason:
                  'absence of a message row is not evidence of failed ingest',
            );
          },
        );
      },
    );

    test('v7 backfills the consolidated indexes onto a v6 database', () async {
      // The `List<Index>` getters these replace were never read by Drift, so
      // a v6 database has none of them. Folding the backfill into an earlier
      // `from <` block would silently skip every database already at v6.
      const consolidated = <String>[
        'idx_metrics_loop_count',
        'idx_metrics_likes',
        'idx_metrics_views',
        'idx_notification_timestamp',
        'idx_notification_is_read',
        'idx_notification_owner_timestamp',
        'idx_pending_upload_status',
        'idx_pending_upload_created',
        'idx_personal_reactions_user',
        'idx_personal_reactions_reaction_id',
        'idx_personal_reactions_addressable_id',
        'idx_personal_reposts_user',
        'idx_personal_reposts_repost_id',
        'idx_personal_reposts_user_created',
      ];

      final schema = await verifier.schemaAt(6);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 20);

      final rows = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
          .get();
      final present = rows.map((row) => row.read<String>('name')).toSet();
      expect(present, containsAll(consolidated));
      await db.close();
    });
  });
}
