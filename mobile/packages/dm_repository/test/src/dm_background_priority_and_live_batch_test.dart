// ABOUTME: Verifies background DM sync queries run at QueryPriority.low and
// ABOUTME: live gift-wrap bursts dedup in batch instead of N serial reads.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/live_dm_reads.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    stubQuietLiveDeletions(this);
  }
}

class _CountingMessagesDao extends DirectMessagesDao {
  _CountingMessagesDao(super.attachedDatabase);

  int singleLookupCalls = 0;
  int batchLookupCalls = 0;
  final List<int> batchSizes = [];

  @override
  Future<bool> hasGiftWrap(
    String giftWrapId, {
    required String ownerPubkey,
  }) {
    singleLookupCalls++;
    return super.hasGiftWrap(giftWrapId, ownerPubkey: ownerPubkey);
  }

  @override
  Future<Set<String>> giftWrapIdsPresent(
    Set<String> giftWrapIds, {
    required String ownerPubkey,
  }) {
    batchLookupCalls++;
    batchSizes.add(giftWrapIds.length);
    return super.giftWrapIdsPresent(giftWrapIds, ownerPubkey: ownerPubkey);
  }
}

final String _ownerSecret = '1' * 64;
final String _owner = getPublicKey(_ownerSecret);

void main() {
  setUpAll(() {
    registerFallbackValue(Duration.zero);
  });

  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase.test(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('DmRepository background priority and live batch dedup', () {
    test(
      'live subscription burst of already-processed gift wraps dedups in a '
      'batch query and runs background DM queries at QueryPriority.low',
      () async {
        final observedPriorities = <QueryPriority>[];
        final streamController = StreamController<Event>.broadcast();
        addTearDown(streamController.close);
        void Function(StoredEventsEnd)? onStoredEnd;

        final client = _MockNostrClient();
        when(() => client.connectedRelayCount).thenReturn(1);
        when(() => client.configuredRelayCount).thenReturn(1);
        when(() => client.configuredRelays).thenReturn(const ['wss://r']);
        when(() => client.unsubscribe(any())).thenAnswer((_) async {});
        when(
          () => client.queryEventsDetailed(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            useCache: any(named: 'useCache'),
            tempRelays: any(named: 'tempRelays'),
            relayTypes: any(named: 'relayTypes'),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            acceptRelayClosedWhenOthersAnswered: any(
              named: 'acceptRelayClosedWhenOthersAnswered',
            ),
            timeout: any(named: 'timeout'),
            silentRelayTimeout: any(named: 'silentRelayTimeout'),
          ),
        ).thenAnswer((_) async {
          observedPriorities.add(currentNostrQueryPriority());
          return (events: <Event>[], timedOut: false, noRelays: false);
        });
        when(
          () => client.subscribe(
            any(that: isLiveDmRead),
            subscriptionId: any(named: 'subscriptionId'),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
            onStoredEventsStart: any(named: 'onStoredEventsStart'),
            onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
          ),
        ).thenAnswer((invocation) {
          onStoredEnd =
              invocation.namedArguments[#onStoredEventsEnd]
                  as void Function(StoredEventsEnd)?;
          return streamController.stream;
        });

        final messagesDao = _CountingMessagesDao(db);
        final processedDao = ProcessedGiftWrapsDao(db);
        final conversationsDao = ConversationsDao(db);
        final syncState = DmSyncState(prefs);

        // Seed 12 already-processed gift wraps in the dedup ledger.
        final wraps = <Event>[];
        const baseCreatedAt = 1750000000;
        for (var i = 0; i < 12; i++) {
          final wrap = Event(
            '2' * 64,
            EventKind.giftWrap,
            [
              ['p', _owner],
            ],
            'ciphertext-$i',
            createdAt: baseCreatedAt + i * 10,
          );
          wraps.add(wrap);
          await processedDao.record(giftWrapId: wrap.id, ownerPubkey: _owner);
        }

        final repo = DmRepository(
          nostrClient: client,
          directMessagesDao: messagesDao,
          conversationsDao: conversationsDao,
          processedGiftWrapsDao: processedDao,
          removedConversationsDao: RemovedConversationsDao(db),
          outgoingDmsDao: OutgoingDmsDao(db),
          reactionsRepository: DmReactionsRepository(
            reactionsDao: DmReactionsDao(db),
            conversationsDao: conversationsDao,
            directMessagesDao: messagesDao,
            userPubkey: _owner,
          ),
          syncState: syncState,
          userPubkey: _owner,
          signer: LocalNostrSigner(_ownerSecret),
        );
        addTearDown(repo.stopListening);

        await repo.startListening();

        // Replay all 12 already-processed wraps in one live catch-up burst.
        wraps.forEach(streamController.add);
        onStoredEnd?.call(StoredEventsEnd(deliveredEventCount: wraps.length));

        // Let the coalesced microtask batch and catch-up commit settle.
        for (var i = 0; i < 10; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }

        // At most the leading wrap runs individually while the remaining burst
        // coalesces into a single batched IN query instead of 12 serial reads.
        expect(messagesDao.singleLookupCalls, lessThanOrEqualTo(1));
        expect(messagesDao.batchLookupCalls, greaterThanOrEqualTo(1));
        expect(
          messagesDao.batchSizes.reduce((a, b) => a + b),
          greaterThanOrEqualTo(wraps.length - 1),
        );

        // Wire boundary still advanced to the newest replayed wrap.
        expect(
          syncState.newestWireSyncedAt(_owner),
          equals(baseCreatedAt + 11 * 10),
        );

        // Every background DM relay read (own inbox / history drain) ran at low
        // priority so foreground UI queries always pre-empt it.
        expect(observedPriorities, isNotEmpty);
        expect(
          observedPriorities.every((p) => p == QueryPriority.low),
          isTrue,
        );
      },
    );
  });
}
