import 'dart:async';

import 'package:cache_sync/cache_sync.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../cache_sync/test/fake_cache_dao.dart';

class _MockNostrClient extends Mock implements NostrClient {
  _MockNostrClient() {
    registerFallbackValue(Duration.zero);
    when(
      () => queryEventsDetailed(
        any(),
        requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
        timeout: any(named: 'timeout'),
      ),
    ).thenAnswer(
      (_) async => (events: <Event>[], timedOut: false, noRelays: false),
    );
    // The repository also asks whether the account has no contact list at all.
    // No relay answers that here; a test that needs an answer stubs its own.
    when(
      () => readEvents(
        any(),
        useCache: false,
        requireAllRelaysSettled: true,
        timeout: any(named: 'timeout'),
      ),
    ).thenAnswer(
      (_) async => const QueryResult(events: [], endedBy: QueryEnd.noRelay),
    );
  }
}

class _MockEvent extends Mock implements Event {
  _MockEvent() {
    when(
      () => createdAt,
    ).thenReturn(DateTime.now().millisecondsSinceEpoch ~/ 1000);
    when(() => id).thenReturn('e' * 64);
    when(() => pubkey).thenReturn(
      'a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1',
    );
    when(() => kind).thenReturn(EventKind.contactList);
    when(() => tags).thenReturn(const []);
    when(() => content).thenReturn('');
  }
}

class _FakeContactList extends Fake implements ContactList {}

void main() {
  const ownerPubkey =
      'a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1';
  const creatorPubkey =
      'b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2';

  late _MockNostrClient nostrClient;
  late FollowRepository repository;
  late FakeCacheDao cacheDao;
  late StreamController<Event> contactListEvents;
  late Set<String> blockedPubkeys;
  var subscribeCalls = 0;

  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(_FakeContactList());
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'following_list_$ownerPubkey': '["$creatorPubkey"]',
    });
    cacheDao = FakeCacheDao();
    await CacheSync.init(dao: cacheDao);
    nostrClient = _MockNostrClient();
    contactListEvents = StreamController<Event>.broadcast(sync: true);
    blockedPubkeys = {};
    subscribeCalls = 0;

    when(() => nostrClient.hasKeys).thenReturn(true);
    when(() => nostrClient.publicKey).thenReturn(ownerPubkey);
    when(() => nostrClient.unsubscribe(any())).thenAnswer((_) async {});
    when(
      () => nostrClient.subscribe(
        any(),
        subscriptionId: any(named: 'subscriptionId'),
        tempRelays: any(named: 'tempRelays'),
        targetRelays: any(named: 'targetRelays'),
        relayTypes: any(named: 'relayTypes'),
        sendAfterAuth: any(named: 'sendAfterAuth'),
        onEose: any(named: 'onEose'),
      ),
    ).thenAnswer((_) {
      subscribeCalls++;
      return subscribeCalls == 1
          ? const Stream<Event>.empty()
          : contactListEvents.stream;
    });

    repository = FollowRepository(
      nostrClient: nostrClient,
      blockedPubkeys: (_) => blockedPubkeys,
      isCacheInitialized: () => false,
      getCachedEventsByKind: (_) => const <Event>[],
      cacheUserEvent: (_) {},
      indexerRelayUrls: const [],
      queryContactList:
          ({
            required eventStream,
            required pubkey,
            fallbackTimeoutSeconds = 10,
          }) async => null,
    );
  });

  tearDown(() async {
    await repository.dispose();
    await contactListEvents.close();
  });

  group('hasPendingContactListChange', () {
    test('is true while an unfollow waits to publish, false once it '
        'settles', () async {
      final publish = Completer<Event?>();
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) => publish.future);
      await repository.initialize();
      expect(repository.hasPendingContactListChange, isFalse);

      final unfollow = repository.unfollow(creatorPubkey);
      await pumpEventQueue();
      expect(repository.followingPubkeys, isNot(contains(creatorPubkey)));
      expect(repository.hasPendingContactListChange, isTrue);

      publish.complete(_MockEvent());
      await unfollow;
      expect(repository.hasPendingContactListChange, isFalse);
    });
  });

  group('settledChanges', () {
    test('fires when a follow finishes publishing, though the list does not '
        'change then', () async {
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => _MockEvent());
      await repository.initialize();
      var settled = 0;
      var lists = 0;
      final subscriptions = [
        repository.settledChanges.listen((_) => settled++),
        repository.followingStream.listen((_) => lists++),
      ];
      addTearDown(
        () => Future.wait([for (final s in subscriptions) s.cancel()]),
      );
      await pumpEventQueue();
      lists = 0;

      await repository.follow(
        'c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3',
      );
      await pumpEventQueue();

      // One list change, the optimistic one; the settle came after it.
      expect(lists, equals(1));
      expect(settled, greaterThanOrEqualTo(1));
      expect(repository.hasPendingContactListChange, isFalse);
      expect(repository.isFollowingConfirmedByRelay, isTrue);
    });

    test('fires when a relay confirms the list', () async {
      await repository.initialize();
      var settled = 0;
      final subscription = repository.settledChanges.listen((_) => settled++);
      addTearDown(subscription.cancel);
      final event = _MockEvent();
      when(() => event.pubkey).thenReturn(ownerPubkey);
      when(() => event.kind).thenReturn(EventKind.contactList);
      when(() => event.tags).thenReturn([
        ['p', creatorPubkey],
      ]);

      contactListEvents.add(event);
      await pumpEventQueue();

      expect(repository.isFollowingConfirmedByRelay, isTrue);
      expect(settled, greaterThanOrEqualTo(1));
    });
  });

  group('settled by relay', () {
    // The conclusive read of the account's own kind 3: straight from the
    // relays, never from the cache.
    void stubConclusiveRead(FutureOr<QueryResult> Function() result) {
      when(
        () => nostrClient.readEvents(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((_) async => result());
    }

    Event ownContactList({int? createdAt, String? id}) {
      final event = _MockEvent();
      when(() => event.pubkey).thenReturn(ownerPubkey);
      when(() => event.kind).thenReturn(EventKind.contactList);
      when(() => event.tags).thenReturn([
        ['p', creatorPubkey],
      ]);
      if (createdAt != null) when(() => event.createdAt).thenReturn(createdAt);
      if (id != null) when(() => event.id).thenReturn(id);
      return event;
    }

    test('every network relay answering "none" settles the list', () async {
      SharedPreferences.setMockInitialValues({});
      stubConclusiveRead(
        () => const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 2,
        ),
      );

      await repository.initialize();
      await pumpEventQueue();

      expect(repository.isFollowingSettledByRelay, isTrue);
      expect(repository.isFollowingConfirmedByRelay, isFalse);
    });

    test('every network relay answering "none" leaves a cached list that '
        'names follows unsettled', () async {
      stubConclusiveRead(
        () => const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 2,
        ),
      );

      await repository.initialize();
      await pumpEventQueue();

      // The read was made: the cached list, not a missing answer, is what
      // keeps the list unsettled.
      verify(
        () => nostrClient.readEvents(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
          timeout: any(named: 'timeout'),
        ),
      ).called(1);
      expect(repository.followingPubkeys, [creatorPubkey]);
      expect(repository.isFollowingSettledByRelay, isFalse);
    });

    test('a relay copy older than the list a read adopted ends what a "none" '
        'answer settled', () async {
      SharedPreferences.setMockInitialValues({});
      stubConclusiveRead(
        () => const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );
      await repository.initialize();
      await pumpEventQueue();
      expect(repository.isFollowingSettledByRelay, isTrue);
      final read = ownContactList(createdAt: 2000000100, id: 'b' * 64);
      when(() => read.tags).thenReturn([]);
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (events: <Event>[read], timedOut: false, noRelays: false),
      );
      expect(await repository.refreshFollowingForFeed(), isTrue);
      final older = ownContactList(createdAt: 2000000000, id: 'a' * 64);
      when(() => older.tags).thenReturn([]);

      contactListEvents.add(older);
      await pumpEventQueue();

      expect(repository.followingPubkeys, isEmpty);
      expect(repository.isFollowingConfirmedByRelay, isTrue);
      expect(repository.isFollowingSettledByRelay, isFalse);
    });

    for (final (why, result) in [
      (
        'only the cache relay answered',
        const QueryResult(events: [], endedBy: QueryEnd.complete),
      ),
      (
        'a readable relay never took the request',
        const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
          unsentNetworkRelayCount: 1,
        ),
      ),
      (
        'the read ran out of time',
        const QueryResult(
          events: [],
          endedBy: QueryEnd.deadline,
          answeredNetworkRelayCount: 1,
        ),
      ),
      (
        'a relay may have capped its answer',
        const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
          hasCapEvidence: true,
        ),
      ),
    ]) {
      test('an empty answer settles nothing when $why', () async {
        stubConclusiveRead(() => result);

        await repository.initialize();
        await pumpEventQueue();

        // The read was made: the answer, not a missing call, is what
        // settled nothing.
        verify(
          () => nostrClient.readEvents(
            any(),
            useCache: false,
            requireAllRelaysSettled: true,
            timeout: any(named: 'timeout'),
          ),
        ).called(1);
        expect(repository.isFollowingSettledByRelay, isFalse);
      });
    }

    test('a kind 3 the startup probe finds is left to the subscription and '
        'settles nothing by itself', () async {
      final event = ownContactList();
      stubConclusiveRead(
        () => QueryResult(
          events: [event],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );

      await repository.initialize();
      await pumpEventQueue();

      verify(
        () => nostrClient.readEvents(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
          timeout: any(named: 'timeout'),
        ),
      ).called(1);
      expect(repository.isFollowingSettledByRelay, isFalse);
    });

    test('a startup probe that fails settles nothing', () async {
      when(
        () => nostrClient.readEvents(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
          timeout: any(named: 'timeout'),
        ),
      ).thenThrow(StateError('relay pool closed'));

      await repository.initialize();
      await pumpEventQueue();

      expect(repository.isInitialized, isTrue);
      expect(repository.isFollowingSettledByRelay, isFalse);
    });

    test('initialized completes without waiting for the startup probe, '
        'which settles the list when it answers', () async {
      SharedPreferences.setMockInitialValues({});
      final probe = Completer<QueryResult>();
      stubConclusiveRead(() => probe.future);
      final settledWhenFired = <bool>[];
      final subscription = repository.settledChanges.listen(
        (_) => settledWhenFired.add(repository.isFollowingSettledByRelay),
      );
      addTearDown(subscription.cancel);

      await repository.initialize();
      await repository.initialized;

      expect(repository.isInitialized, isTrue);
      expect(probe.isCompleted, isFalse);
      expect(repository.isFollowingSettledByRelay, isFalse);
      expect(settledWhenFired, isNot(contains(isTrue)));

      probe.complete(
        const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );
      await pumpEventQueue();

      expect(repository.isFollowingSettledByRelay, isTrue);
      expect(settledWhenFired.last, isTrue);
    });

    test('a replay does not settle cached membership after an offline '
        'unfollow and restart', () async {
      final event = ownContactList(createdAt: 2000000000, id: 'a' * 64);
      SharedPreferences.setMockInitialValues({
        FollowingCacheRecord.storageKey(ownerPubkey): FollowingCacheRecord(
          pubkeys: const [],
          createdAt: event.createdAt,
          eventId: event.id,
        ).encode(),
      });
      await repository.initialize();

      contactListEvents.add(event);

      expect(repository.followingPubkeys, isEmpty);
      expect(repository.hasPendingContactListChange, isFalse);
      expect(repository.isFollowingConfirmedByRelay, isTrue);
      expect(repository.isFollowingSettledByRelay, isFalse);

      final published = ownContactList(createdAt: 2000000100, id: 'b' * 64);
      when(() => published.tags).thenReturn([]);
      contactListEvents.add(published);

      expect(repository.isFollowingSettledByRelay, isTrue);
    });

    test(
      'intentionally omitting a blocked follow still settles membership',
      () async {
        blockedPubkeys.add(creatorPubkey);
        when(
          () => nostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => _MockEvent());
        await repository.initialize();

        await repository.republishContactList();

        expect(repository.followingPubkeys, [creatorPubkey]);
        expect(repository.isFollowingSettledByRelay, isTrue);
      },
    );

    test('unblocking a follow the published list left out keeps the list '
        'settled', () async {
      blockedPubkeys.add(creatorPubkey);
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => _MockEvent());
      await repository.initialize();
      await repository.republishContactList();
      expect(repository.isFollowingSettledByRelay, isTrue);

      blockedPubkeys.clear();

      expect(repository.followingPubkeys, [creatorPubkey]);
      expect(repository.isFollowingSettledByRelay, isTrue);
    });

    test('a blocked account the relay copy still lists does not keep the '
        'list unsettled', () async {
      final event = ownContactList(createdAt: 2000000000, id: 'a' * 64);
      SharedPreferences.setMockInitialValues({
        FollowingCacheRecord.storageKey(ownerPubkey): FollowingCacheRecord(
          pubkeys: const [],
          createdAt: event.createdAt,
          eventId: event.id,
        ).encode(),
      });
      await repository.initialize();
      contactListEvents.add(event);
      expect(repository.isFollowingSettledByRelay, isFalse);

      blockedPubkeys.add(creatorPubkey);

      expect(repository.followingPubkeys, isEmpty);
      expect(repository.isFollowingSettledByRelay, isTrue);
    });

    test('a probe that answers after the account changed settles '
        'nothing', () async {
      final probe = Completer<QueryResult>();
      stubConclusiveRead(() => probe.future);
      await repository.initialize();

      when(() => nostrClient.publicKey).thenReturn('d' * 64);
      probe.complete(
        const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );
      await pumpEventQueue();

      expect(repository.isFollowingSettledByRelay, isFalse);
    });

    test('settledChanges fires once initialization has completed', () async {
      final initializedWhenFired = <bool>[];
      final subscription = repository.settledChanges.listen(
        (_) => initializedWhenFired.add(repository.isInitialized),
      );
      addTearDown(subscription.cancel);

      await repository.initialize();

      expect(initializedWhenFired, contains(isTrue));
    });

    test('a contact list event fires settledChanges when it first confirms '
        'the list or is newer than the one held, not on a replay', () async {
      await repository.initialize();
      await pumpEventQueue();
      var settled = 0;
      final subscription = repository.settledChanges.listen((_) => settled++);
      addTearDown(subscription.cancel);
      final first = ownContactList(createdAt: 2000000000, id: 'a' * 64);

      contactListEvents.add(first);
      await pumpEventQueue();
      expect(repository.isFollowingConfirmedByRelay, isTrue);
      expect(settled, equals(1));

      // A relay replaying the event already held is no new evidence.
      contactListEvents.add(first);
      await pumpEventQueue();
      expect(settled, equals(1));

      contactListEvents.add(
        ownContactList(createdAt: 2000000100, id: 'b' * 64),
      );
      await pumpEventQueue();
      expect(settled, equals(2));
    });

    test('a relay copy of a list the feed read adopted first settles it and '
        'fires settledChanges', () async {
      await repository.initialize();
      contactListEvents.add(
        ownContactList(createdAt: 2000000000, id: 'a' * 64),
      );
      await pumpEventQueue();
      expect(repository.isFollowingSettledByRelay, isTrue);
      final newer = ownContactList(createdAt: 2000000100, id: 'b' * 64);
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (events: <Event>[newer], timedOut: false, noRelays: false),
      );
      expect(await repository.refreshFollowingForFeed(), isTrue);
      await pumpEventQueue();
      expect(repository.isFollowingSettledByRelay, isFalse);
      var settled = 0;
      final subscription = repository.settledChanges.listen((_) => settled++);
      addTearDown(subscription.cancel);

      contactListEvents.add(newer);
      await pumpEventQueue();

      expect(repository.isFollowingSettledByRelay, isTrue);
      expect(settled, equals(1));
    });

    test('a weak "none" from the feed refresh settles nothing itself, and '
        'asks the relays conclusively', () async {
      SharedPreferences.setMockInitialValues({});
      var strict = const QueryResult(events: [], endedBy: QueryEnd.complete);
      stubConclusiveRead(() => strict);
      await repository.initialize();
      await pumpEventQueue();
      expect(repository.isFollowingSettledByRelay, isFalse);

      // The cache relay alone answered the weak read too.
      expect(await repository.refreshFollowingForFeed(), isTrue);
      await pumpEventQueue();
      expect(repository.isFollowingSettledByRelay, isFalse);

      strict = const QueryResult(
        events: [],
        endedBy: QueryEnd.complete,
        answeredNetworkRelayCount: 1,
      );
      expect(await repository.refreshFollowingForFeed(), isTrue);
      await pumpEventQueue();
      expect(repository.isFollowingSettledByRelay, isTrue);
    });
  });

  group('rolledBackFollowStream', () {
    const followed =
        'c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3';

    test('emits the account whose follow failed to publish and was rolled '
        'back', () async {
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenThrow(Exception('publish failed'));
      await repository.initialize();
      final rolledBack = <String>[];
      final subscription = repository.rolledBackFollowStream.listen(
        rolledBack.add,
      );
      addTearDown(subscription.cancel);

      await expectLater(repository.follow(followed), throwsException);

      expect(repository.followingPubkeys, isNot(contains(followed)));
      expect(rolledBack, equals([followed]));
    });

    test('a failed publish is a success, and no rollback, when the relays '
        'already hold a contact list that follows the account', () async {
      // Followed on another device: the read before the publish finds it.
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (
          events: [
            Event(ownerPubkey, EventKind.contactList, [
              ['p', creatorPubkey],
              ['p', followed],
            ], ''),
          ],
          timedOut: false,
          noRelays: false,
        ),
      );
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenThrow(Exception('publish failed'));
      await repository.initialize();
      final rolledBack = <String>[];
      final subscription = repository.rolledBackFollowStream.listen(
        rolledBack.add,
      );
      addTearDown(subscription.cancel);

      // Nothing of this follow reached a relay, and none of it was needed.
      expect(
        await repository.followWithResult(followed),
        equals(FollowOutcome.unchanged),
      );

      expect(rolledBack, isEmpty);
      expect(repository.followingPubkeys, contains(followed));
      expect(repository.hasPendingContactListChange, isFalse);
    });

    test('stays silent for a follow that publishes', () async {
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => _MockEvent());
      await repository.initialize();
      final rolledBack = <String>[];
      final subscription = repository.rolledBackFollowStream.listen(
        rolledBack.add,
      );
      addTearDown(subscription.cancel);

      await repository.follow(followed);

      expect(repository.followingPubkeys, contains(followed));
      expect(rolledBack, isEmpty);
    });
  });

  group('localFollowEditStream', () {
    const followed =
        'c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3';

    void stubPublish({bool fails = false}) {
      final publish = when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      );
      if (fails) {
        publish.thenThrow(Exception('publish failed'));
      } else {
        publish.thenAnswer((_) async => _MockEvent());
      }
    }

    /// The accounts named so far, each with whether the list followed it at
    /// that moment.
    List<({String pubkey, bool wasFollowed})> recordEdits() {
      final edits = <({String pubkey, bool wasFollowed})>[];
      final subscription = repository.localFollowEditStream.listen(
        (pubkey) => edits.add((
          pubkey: pubkey,
          wasFollowed: repository.isFollowing(pubkey),
        )),
      );
      addTearDown(subscription.cancel);
      return edits;
    }

    test('names the account the viewer follows, before the list shows '
        'it', () async {
      stubPublish();
      await repository.initialize();
      final edits = recordEdits();

      await repository.follow(followed);

      expect(edits, equals([(pubkey: followed, wasFollowed: false)]));
      expect(repository.isFollowing(followed), isTrue);
    });

    test('names the account the viewer unfollows, before the list drops '
        'it', () async {
      stubPublish();
      await repository.initialize();
      final edits = recordEdits();

      await repository.unfollow(creatorPubkey);

      expect(edits, equals([(pubkey: creatorPubkey, wasFollowed: true)]));
      expect(repository.isFollowing(creatorPubkey), isFalse);
    });

    test('names a follow once when its publish fails and the list takes it '
        'back', () async {
      stubPublish(fails: true);
      await repository.initialize();
      final edits = recordEdits();

      await expectLater(repository.follow(followed), throwsException);

      expect(edits, equals([(pubkey: followed, wasFollowed: false)]));
      expect(repository.isFollowing(followed), isFalse);
    });

    test('stays silent when a relay sends a list that follows someone '
        'new', () async {
      await repository.initialize();
      final edits = recordEdits();
      final event = _MockEvent();
      when(() => event.pubkey).thenReturn(ownerPubkey);
      when(() => event.kind).thenReturn(EventKind.contactList);
      when(() => event.tags).thenReturn([
        ['p', creatorPubkey],
        ['p', followed],
      ]);

      contactListEvents.add(event);
      await pumpEventQueue();

      expect(repository.isFollowing(followed), isTrue);
      expect(edits, isEmpty);
    });

    test('stays silent for a follow of someone already followed', () async {
      stubPublish();
      await repository.initialize();
      final edits = recordEdits();

      expect(
        await repository.followWithResult(creatorPubkey),
        equals(FollowOutcome.unchanged),
      );

      expect(edits, isEmpty);
    });
  });

  group('offline edits', () {
    late List<({bool isFollow, String pubkey})> queued;
    late FollowRepository offline;
    late bool coalesceOpposites;

    setUp(() {
      queued = [];
      coalesceOpposites = false;
      offline = FollowRepository(
        nostrClient: nostrClient,
        isCacheInitialized: () => false,
        getCachedEventsByKind: (_) => const <Event>[],
        cacheUserEvent: (_) {},
        indexerRelayUrls: const [],
        isOnline: () => false,
        queueOfflineAction: ({required isFollow, required pubkey}) async {
          final previous = queued.length;
          if (coalesceOpposites) {
            queued.removeWhere(
              (action) =>
                  action.pubkey == pubkey && action.isFollow != isFollow,
            );
          }
          if (queued.length != previous) return false;
          queued.add((isFollow: isFollow, pubkey: pubkey));
          return true;
        },
        queryContactList:
            ({
              required eventStream,
              required pubkey,
              fallbackTimeoutSeconds = 10,
            }) async => null,
      );
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => _MockEvent());
    });

    tearDown(() => offline.dispose());

    test(
      'opposite offline edits that cancel leave no pending marker',
      () async {
        coalesceOpposites = true;
        await offline.initialize();
        await offline.unfollow(creatorPubkey);
        expect(offline.hasPendingContactListChange, isTrue);

        await offline.follow(creatorPubkey);

        expect(queued, isEmpty);
        expect(offline.hasPendingContactListChange, isFalse);
      },
    );

    test('a follow queued offline is pending until the queue executes '
        'it', () async {
      const followed =
          'c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3';
      await offline.initialize();
      var settled = 0;
      final subscription = offline.settledChanges.listen((_) => settled++);
      addTearDown(subscription.cancel);

      await offline.follow(followed);
      expect(queued.single.isFollow, isTrue);
      expect(offline.hasPendingContactListChange, isTrue);

      settled = 0;
      await offline.executeFollowAction(followed);
      expect(offline.hasPendingContactListChange, isFalse);
      expect(settled, greaterThanOrEqualTo(1));
    });

    test('an unfollow queued offline is pending until the queue executes '
        'it', () async {
      await offline.initialize();

      await offline.unfollow(creatorPubkey);
      expect(queued.single.isFollow, isFalse);
      expect(offline.hasPendingContactListChange, isTrue);

      await offline.executeUnfollowAction(creatorPubkey);
      expect(offline.hasPendingContactListChange, isFalse);
    });

    group('confirmedUnfollowStream', () {
      late List<String> confirmed;

      Future<void> queueUnfollow() async {
        await offline.initialize();
        confirmed = [];
        final subscription = offline.confirmedUnfollowStream.listen(
          confirmed.add,
        );
        addTearDown(subscription.cancel);
        await offline.unfollow(creatorPubkey);
        expect(queued.single.isFollow, isFalse);
        expect(offline.followingPubkeys, isNot(contains(creatorPubkey)));
      }

      test('stays silent for an unfollow that is only queued, and emits '
          'once the queue publishes it', () async {
        await queueUnfollow();
        expect(confirmed, isEmpty);

        await offline.executeUnfollowAction(creatorPubkey);

        expect(confirmed, equals([creatorPubkey]));
      });

      test('stays silent when the queued unfollow fails to publish', () async {
        await queueUnfollow();
        when(
          () => nostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenThrow(Exception('publish failed'));

        await expectLater(
          offline.executeUnfollowAction(creatorPubkey),
          throwsException,
        );

        expect(confirmed, isEmpty);
      });

      test('stays silent when the queued unfollow is withheld because the '
          'current contact list could not be read', () async {
        await queueUnfollow();
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: true, noRelays: false),
        );

        await offline.executeUnfollowAction(creatorPubkey);

        expect(confirmed, isEmpty);
      });

      test('emits for a queued unfollow that was withheld once the '
          'broadcast publishes', () async {
        await queueUnfollow();
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        await offline.executeUnfollowAction(creatorPubkey);
        expect(confirmed, isEmpty);
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: false, noRelays: false),
        );

        expect(await offline.retryPendingContactListBroadcast(), isTrue);

        expect(confirmed, equals([creatorPubkey]));
      });

      test('stays silent when a later follow superseded the queued '
          'unfollow', () async {
        await queueUnfollow();
        await offline.follow(creatorPubkey);
        expect(offline.followingPubkeys, contains(creatorPubkey));

        // The queue runs both in order: the stale unfollow, then the follow.
        await offline.executeUnfollowAction(creatorPubkey);
        await offline.executeFollowAction(creatorPubkey);

        expect(confirmed, isEmpty);
        expect(offline.followingPubkeys, contains(creatorPubkey));
      });
    });
  });

  group('unfollow', () {
    test('emits only after a local unfollow succeeds', () async {
      final published = _MockEvent();
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => published);

      final removals = <String>[];
      final subscription = repository.confirmedUnfollowStream.listen(
        removals.add,
      );
      addTearDown(subscription.cancel);

      await repository.initialize();
      await repository.unfollow(creatorPubkey);

      expect(removals, [creatorPubkey]);
    });

    test('does not emit when the broadcast is withheld because the current '
        'contact list could not be read', () async {
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (events: <Event>[], timedOut: true, noRelays: false),
      );
      await repository.initialize();
      final removals = <String>[];
      final subscription = repository.confirmedUnfollowStream.listen(
        removals.add,
      );
      addTearDown(subscription.cancel);

      await repository.unfollow(creatorPubkey);

      // The unfollow stands locally and waits to be published.
      expect(repository.isFollowing(creatorPubkey), isFalse);
      expect(repository.hasPendingContactListChange, isTrue);
      verifyNever(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      );
      expect(removals, isEmpty);
    });

    group('withheld', () {
      late List<String> removals;

      void stubRead({required bool timedOut}) =>
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer(
            (_) async =>
                (events: <Event>[], timedOut: timedOut, noRelays: false),
          );

      Future<void> unfollowWithheld() async {
        when(
          () => nostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => _MockEvent());
        stubRead(timedOut: true);
        await repository.initialize();
        removals = [];
        final subscription = repository.confirmedUnfollowStream.listen(
          removals.add,
        );
        addTearDown(subscription.cancel);
        await repository.unfollow(creatorPubkey);
        expect(removals, isEmpty);
        expect(repository.hasPendingContactListChange, isTrue);
      }

      test('emits once the withheld broadcast publishes', () async {
        await unfollowWithheld();
        stubRead(timedOut: false);

        expect(await repository.retryPendingContactListBroadcast(), isTrue);

        expect(removals, equals([creatorPubkey]));

        // Once: a later publish does not confirm it again.
        await repository.follow('c3' * 32);
        expect(removals, equals([creatorPubkey]));
      });

      test('stays silent while the retry is withheld too', () async {
        await unfollowWithheld();

        expect(await repository.retryPendingContactListBroadcast(), isFalse);

        expect(removals, isEmpty);
      });

      test('stays silent when the account is followed again before the '
          'broadcast publishes', () async {
        await unfollowWithheld();
        stubRead(timedOut: false);

        await repository.follow(creatorPubkey);

        expect(repository.isFollowing(creatorPubkey), isTrue);
        expect(removals, isEmpty);
      });
    });

    test('does not emit when an optimistic unfollow rolls back', () async {
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => null);

      await repository.initialize();
      final removals = <String>[];
      final subscription = repository.confirmedUnfollowStream.listen(
        removals.add,
      );
      addTearDown(subscription.cancel);

      await expectLater(repository.unfollow(creatorPubkey), throwsException);

      expect(repository.isFollowing(creatorPubkey), isTrue);
      expect(removals, isEmpty);
    });
  });

  group('executeUnfollowAction', () {
    test('emits once a queued unfollow is published', () async {
      final published = _MockEvent();
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => published);

      await repository.initialize();
      final removals = <String>[];
      final subscription = repository.confirmedUnfollowStream.listen(
        removals.add,
      );
      addTearDown(subscription.cancel);

      await repository.executeUnfollowAction(creatorPubkey);

      expect(removals, [creatorPubkey]);
    });

    test('does not emit when the queued unfollow fails to publish', () async {
      when(
        () => nostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((_) async => null);

      await repository.initialize();
      final removals = <String>[];
      final subscription = repository.confirmedUnfollowStream.listen(
        removals.add,
      );
      addTearDown(subscription.cancel);

      await expectLater(
        repository.executeUnfollowAction(creatorPubkey),
        throwsException,
      );

      expect(removals, isEmpty);
    });
  });

  group('refreshFollowingForFeed', () {
    test('only the feed read skips relay list discovery', () async {
      SharedPreferences.setMockInitialValues({});
      await repository.initialize();
      final forDisplay = <bool>[];
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: true,
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((_) async {
        forDisplay.add(NostrClient.isReadingForDisplay);
        return (events: <Event>[], timedOut: true, noRelays: false);
      });

      await repository.refreshFollowingForFeed();
      await repository.follow(creatorPubkey);

      expect(forDisplay, [true, false]);
    });

    test(
      'adopts relay follows without dropping a pending local follow',
      () async {
        SharedPreferences.setMockInitialValues({});
        await repository.initialize();
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: true, noRelays: false),
        );
        await repository.follow(creatorPubkey);
        final remoteCreator = 'd' * 64;
        when(
          () => nostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (
            events: [
              Event(ownerPubkey, EventKind.contactList, [
                ['p', remoteCreator],
              ], ''),
            ],
            timedOut: false,
            noRelays: false,
          ),
        );
        expect(await repository.refreshFollowingForFeed(), isTrue);
        expect(repository.followingPubkeys, [remoteCreator, creatorPubkey]);
      },
    );

    test('without keys it stays unknown without querying relays', () async {
      when(() => nostrClient.hasKeys).thenReturn(false);
      expect(await repository.refreshFollowingForFeed(), isFalse);
      verifyNever(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      );
    });

    for (final (timedOut, noRelays) in [
      (false, false),
      (true, false),
      (false, true),
    ]) {
      test(
        'empty detailed read: timedOut $timedOut, noRelays $noRelays',
        () async {
          SharedPreferences.setMockInitialValues({});
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer(
            (_) async =>
                (events: <Event>[], timedOut: timedOut, noRelays: noRelays),
          );
          await repository.initialize();
          await pumpEventQueue();
          clearInteractions(nostrClient);
          expect(
            await repository.refreshFollowingForFeed(),
            !timedOut && !noRelays,
          );
          verify(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              timeout: any(named: 'timeout'),
            ),
          ).called(1);
          expect(repository.followingPubkeys, isEmpty);
          expect(repository.isFollowingConfirmedByRelay, isFalse);
          // The detailed read cannot tell a cache-only answer from a
          // relay's, so on its own it never settles the list as empty.
          expect(repository.isFollowingSettledByRelay, isFalse);
        },
      );
    }
    for (final transition in [
      'changed account',
      'signed out',
      'disposing',
      'disposed',
    ]) {
      test(
        'ignores a completed read after $transition',
        () async {
          SharedPreferences.setMockInitialValues({});
          await repository.initialize();
          final result =
              Completer<({List<Event> events, bool timedOut, bool noRelays})>();
          when(
            () => nostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((_) => result.future);
          final pending = repository.refreshFollowingForFeed();
          final unsubscribe = Completer<void>();
          Future<void>? disposing;
          switch (transition) {
            case 'changed account':
              when(() => nostrClient.publicKey).thenReturn('c' * 64);
            case 'signed out':
              when(() => nostrClient.hasKeys).thenReturn(false);
            case 'disposing':
              when(
                () => nostrClient.unsubscribe(any()),
              ).thenAnswer((_) => unsubscribe.future);
              disposing = repository.dispose();
            case 'disposed':
              await repository.dispose();
          }
          result.complete((
            events: [
              Event(ownerPubkey, EventKind.contactList, const [
                ['p', creatorPubkey],
              ], ''),
            ],
            timedOut: false,
            noRelays: false,
          ));
          try {
            expect(await pending, isFalse);
            expect(repository.followingPubkeys, isEmpty);
          } finally {
            unsubscribe.complete();
            await disposing;
          }
        },
      );
    }
  });

  group('isFollowingConfirmedByRelay', () {
    test('is false when the relay returned no contact list', () async {
      await repository.initialize();

      expect(repository.isFollowing(creatorPubkey), isTrue);
      expect(repository.isFollowingConfirmedByRelay, isFalse);
    });

    test('is true once a relay contact list is processed', () async {
      await repository.initialize();
      contactListEvents.add(
        Event(
          ownerPubkey,
          EventKind.contactList,
          const [
            ['p', creatorPubkey],
          ],
          '',
          createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 + 1,
        ),
      );

      expect(repository.isFollowingConfirmedByRelay, isTrue);
    });
  });

  group('contact list adoption', () {
    test(
      'emits when a newer contact list removes a followed creator',
      () async {
        final removal = Completer<String>();
        final subscription = repository.confirmedUnfollowStream.listen((
          pubkey,
        ) {
          if (!removal.isCompleted) removal.complete(pubkey);
        });
        addTearDown(subscription.cancel);

        await repository.initialize();
        contactListEvents.add(
          Event(
            ownerPubkey,
            EventKind.contactList,
            const <List<String>>[],
            '',
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000 + 1,
          ),
        );

        expect(await removal.future, creatorPubkey);
      },
    );
  });
}
