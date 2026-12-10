// ABOUTME: Provider-level regression tests for moderation version counters
// ABOUTME: Verifies real service notifications reach Riverpod consumers

import 'dart:async';

import 'package:db_client/db_client.dart' hide Filter;
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/relay/relay_type.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _Client extends Mock implements NostrClient {}

void main() {
  setUpAll(() => registerFallbackValue(<Filter>[]));
  group('moderation providers', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    Future<ProviderContainer> buildContainer() async {
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentAuthStateProvider.overrideWithValue(AuthState.unauthenticated),
        ],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('replayed signed mute and cached membership retain the original '
        'edge time and preserve a later grant', () async {
      final owner = 'a' * 64;
      final peer = 'b' * 64;
      final later = '2' * 64;
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      final prefs = await SharedPreferences.getInstance();
      final client = _Client();
      final relay = StreamController<Event>.broadcast(sync: true);
      addTearDown(relay.close);
      final muteAt100 = Event(
        owner,
        10000,
        [
          ['p', peer],
        ],
        '',
        createdAt: 100,
      );
      void Function(StoredEventsEnd)? finishStored;
      when(
        () => client.subscribe(
          any(),
          relayTypes: RelayType.network,
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).thenAnswer((call) {
        finishStored =
            call.namedArguments[#onStoredEventsEnd]
                as void Function(StoredEventsEnd)?;
        return relay.stream;
      });
      when(
        () => client.readCurrentVersion(
          kind: 30000,
          pubkey: owner,
          dTag: 'block',
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => client.readCurrentVersion(kind: 10000, pubkey: owner),
      ).thenAnswer((_) async => CurrentVersionFound(muteAt100));
      ProviderContainer open() => ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
      );
      final original = open();
      final policy = original.read(contentBlocklistRepositoryProvider);
      await policy.syncMuteListsInBackground(client, owner);
      final dao = db.dmPushTicketsDao;
      await dao.store(
        ownerPubkey: owner,
        peerPubkey: peer,
        direction: DmPushTicketDirection.issued,
        ticket: later,
        updatedAt: 200,
      );
      relay.add(muteAt100);
      finishStored!(const StoredEventsEnd(deliveredEventCount: 1));
      await pumpEventQueue();
      expect(policy.hasReconciledOwnListForAccount(owner), isTrue);
      expect(
        (await dao.handoffFor(
          ownerPubkey: owner,
          peerPubkey: peer,
        ))!.hardRevokedThrough,
        100,
      );
      expect(await dao.isRevoked(owner, DmPushTickets.hashOf(later)), isFalse);
      original.dispose();
      final restored = open();
      addTearDown(restored.dispose);
      final restoredPolicy = restored.read(contentBlocklistRepositoryProvider);
      await pumpEventQueue();
      expect(restoredPolicy.dmHiddenPubkeysForAccount(owner), {peer});
      expect(await dao.isRevoked(owner, DmPushTickets.hashOf(later)), isFalse);
      expect(
        (await dao.handoffFor(
          ownerPubkey: owner,
          peerPubkey: peer,
        ))!.hardRevokedThrough,
        100,
      );
    });

    test('a completed block tombstones the owner’s issued ticket even after unblock', () async {
      final owner = 'a' * 64;
      final peer = 'b' * 64;
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      SharedPreferences.setMockInitialValues({
        'blocklist_active_pubkey': owner,
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);
      final policy = container.read(contentBlocklistRepositoryProvider);
      final tickets = DmPushTickets(
        dao: db.dmPushTicketsDao,
        conversationsDao: db.conversationsDao,
        outgoingDmsDao: db.outgoingDmsDao,
        hiddenPeers: policy.dmHiddenPubkeysForAccount,
        hiddenRevision: () => policy.dmHiddenRevision,
        mayIssue: (_) async => true,
        notifyUrl: Uri.https('example.com', '/notify'),
      );
      final initial = (await tickets.ticketFor(owner, peer))!;
      final snapshot = (await tickets.registrationSnapshot(owner))!;
      final blocking = policy.blockUser(peer);
      final unblocking = policy.unblockUser(peer);
      expect(snapshot.isCurrent(), isFalse);
      await blocking;
      await unblocking;
      expect(
        await db.dmPushTicketsDao.isRevoked(
          owner,
          DmPushTickets.hashOf(initial),
        ),
        isTrue,
      );
      final fresh = await tickets.ticketFor(owner, peer);
      expect(fresh != null && fresh != initial, isTrue);
    });

    test('a block made on another device withholds the owner’s queued 1:1 '
        'messages once its mute list arrives (#8353)', () async {
      final owner = testPubkeyFromSeed(4);
      final peer = testPubkeyFromSeed(5);
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      final prefs = await SharedPreferences.getInstance();
      final client = _Client();
      final relay = StreamController<Event>.broadcast(sync: true);
      addTearDown(relay.close);
      final muteFromOtherDevice = Event(
        owner,
        10000,
        [
          ['p', peer],
        ],
        '',
        createdAt: 100,
      );
      void Function(StoredEventsEnd)? finishStored;
      when(
        () => client.subscribe(
          any(),
          relayTypes: RelayType.network,
          onStoredEventsStart: any(named: 'onStoredEventsStart'),
          onStoredEventsEnd: any(named: 'onStoredEventsEnd'),
        ),
      ).thenAnswer((call) {
        finishStored =
            call.namedArguments[#onStoredEventsEnd]
                as void Function(StoredEventsEnd)?;
        return relay.stream;
      });
      when(
        () => client.readCurrentVersion(
          kind: 30000,
          pubkey: owner,
          dTag: 'block',
        ),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      when(
        () => client.readCurrentVersion(kind: 10000, pubkey: owner),
      ).thenAnswer((_) async => CurrentVersionFound(muteFromOtherDevice));
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);
      final policy = container.read(contentBlocklistRepositoryProvider);
      await policy.syncMuteListsInBackground(client, owner);
      await db.outgoingDmsDao.enqueue(
        OutgoingDm(
          id: 'to-peer',
          conversationId: DmRepository.computeConversationId(
            [owner, peer]..sort(),
          ),
          recipientPubkey: peer,
          content: 'queued on this device',
          createdAt: 1700000000,
          rumorEventJson: '{"id":"to-peer","kind":14}',
          recipientWrapStatus: OutgoingWrapStatus.failed,
          selfWrapStatus: OutgoingWrapStatus.failed,
          queuedAt: DateTime.utc(2026, 12),
          ownerPubkey: owner,
        ),
      );

      relay.add(muteFromOtherDevice);
      finishStored!(const StoredEventsEnd(deliveredEventCount: 1));
      await pumpEventQueue();

      expect(policy.isBlocked(peer), isFalse, reason: 'it arrives as a mute');
      expect(policy.shouldFilterFromDms(peer), isTrue);
      expect(
        (await db.outgoingDmsDao.getById('to-peer'))!.recipientWrapStatus,
        OutgoingWrapStatus.withheld,
      );
    });

    test('a block withholds the owner’s queued 1:1 messages and stops their '
        'queued reactions to that peer (#8353)', () async {
      final owner = testPubkeyFromSeed(1);
      final peer = testPubkeyFromSeed(2);
      final other = testPubkeyFromSeed(3);
      final db = AppDatabase.test(NativeDatabase.memory());
      addTearDown(db.close);
      SharedPreferences.setMockInitialValues({
        'blocklist_active_pubkey': owner,
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
      );
      addTearDown(container.dispose);
      String directWith(String pubkey) =>
          DmRepository.computeConversationId([owner, pubkey]..sort());
      OutgoingDm queued(String id, String recipient) => OutgoingDm(
        id: id,
        conversationId: directWith(recipient),
        recipientPubkey: recipient,
        content: 'queued before the block',
        createdAt: 1700000000,
        rumorEventJson: '{"id":"$id","kind":14}',
        recipientWrapStatus: OutgoingWrapStatus.failed,
        selfWrapStatus: OutgoingWrapStatus.failed,
        queuedAt: DateTime.utc(2026, 12),
        ownerPubkey: owner,
      );
      await db.outgoingDmsDao.enqueue(queued('to-peer', peer));
      await db.outgoingDmsDao.enqueue(queued('to-other', other));
      await db.dmReactionsDao.insertOwnReactionSuperseding(
        placeholderId: 'reaction',
        conversationId: directWith(peer),
        targetMessageId: 'target',
        targetMessageAuthor: peer,
        reactorPubkey: owner,
        emoji: '🔥',
        createdAt: 1700000000,
        ownerPubkey: owner,
        rumorEventJson: '{"id":"reaction","kind":7}',
      );

      await container.read(contentBlocklistRepositoryProvider).blockUser(peer);

      expect(
        (await db.outgoingDmsDao.getById('to-peer'))!.recipientWrapStatus,
        OutgoingWrapStatus.withheld,
      );
      expect(
        (await db.outgoingDmsDao.getById('to-other'))!.recipientWrapStatus,
        OutgoingWrapStatus.failed,
      );
      expect(
        (await db.dmReactionsDao.getById(
          id: 'reaction',
          ownerPubkey: owner,
        ))!.publishStatus,
        'blocked',
      );
    });

    test(
      'contentFilterVersionProvider increments from ContentFilterService notifications',
      () async {
        final container = await buildContainer();
        final subscription = container.listen<int>(
          contentFilterVersionProvider,
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(subscription.close);

        final initialVersion = container.read(contentFilterVersionProvider);
        final service = container.read(contentFilterServiceProvider);
        await service.initialized;

        await service.setPreference(
          ContentLabel.flashingLights,
          ContentFilterPreference.hide,
        );

        expect(
          service.getPreference(ContentLabel.flashingLights),
          ContentFilterPreference.hide,
        );
        expect(
          container.read(contentFilterVersionProvider),
          initialVersion + 1,
        );
      },
    );

    test(
      'divineHostFilterVersionProvider increments from DivineHostFilterService notifications',
      () async {
        final container = await buildContainer();
        final subscription = container.listen<int>(
          divineHostFilterVersionProvider,
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(subscription.close);

        final initialVersion = container.read(divineHostFilterVersionProvider);
        final service = container.read(divineHostFilterServiceProvider);

        await service.setShowDivineHostedOnly(false);

        expect(
          container.read(divineHostFilterVersionProvider),
          initialVersion + 1,
        );
      },
    );
  });
}
