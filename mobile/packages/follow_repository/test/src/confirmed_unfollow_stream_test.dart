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
  }
}

class _MockEvent extends Mock implements Event {
  _MockEvent() {
    when(
      () => createdAt,
    ).thenReturn(DateTime.now().millisecondsSinceEpoch ~/ 1000);
    when(() => id).thenReturn('e' * 64);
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
    test('a kind 3 the startup probe finds is left to the subscription and '
        'settles nothing by itself', () async {
      final event = _MockEvent();
      when(() => event.pubkey).thenReturn(ownerPubkey);
      when(() => event.kind).thenReturn(EventKind.contactList);
      when(() => event.tags).thenReturn(const []);
      when(
        () => nostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (events: <Event>[event], timedOut: false, noRelays: false),
      );

      await repository.initialize();

      expect(repository.isFollowingSettledByRelay, isFalse);
    });
  });

  group('offline edits', () {
    late List<({bool isFollow, String pubkey})> queued;
    late FollowRepository offline;

    setUp(() {
      queued = [];
      offline = FollowRepository(
        nostrClient: nostrClient,
        isCacheInitialized: () => false,
        getCachedEventsByKind: (_) => const <Event>[],
        cacheUserEvent: (_) {},
        indexerRelayUrls: const [],
        isOnline: () => false,
        queueOfflineAction: ({required isFollow, required pubkey}) async =>
            queued.add((isFollow: isFollow, pubkey: pubkey)),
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

    test('emits when an unfollow is queued while offline', () async {
      final queuedUnfollows = <String>[];
      final offlineRepository = FollowRepository(
        nostrClient: nostrClient,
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
        isOnline: () => false,
        queueOfflineAction: ({required isFollow, required pubkey}) async {
          if (!isFollow) queuedUnfollows.add(pubkey);
        },
      );
      addTearDown(offlineRepository.dispose);

      await offlineRepository.initialize();
      final removals = <String>[];
      final subscription = offlineRepository.confirmedUnfollowStream.listen(
        removals.add,
      );
      addTearDown(subscription.cancel);

      await offlineRepository.unfollow(creatorPubkey);

      expect(queuedUnfollows, [creatorPubkey]);
      expect(removals, [creatorPubkey]);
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
          // A kind 3 neither lookup found, so initialize already asked.
          expect(
            repository.isFollowingSettledByRelay,
            !timedOut && !noRelays,
          );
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
          // A relay that answered "none" settles the list as empty; a
          // timeout or no relay does not.
          expect(
            repository.isFollowingSettledByRelay,
            !timedOut && !noRelays,
          );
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
