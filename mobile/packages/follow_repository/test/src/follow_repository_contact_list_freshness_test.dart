// ABOUTME: Reproduction for #8266 — contact-list selection must follow NIP-01
// ABOUTME: (newest created_at wins), not "whichever list has more p tags".

import 'dart:async';

import 'package:cache_sync/cache_sync.dart';
import 'package:db_client/db_client.dart' show MyFollowersDao;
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

class _MockEvent extends Mock implements Event {}

class _MockMyFollowersDao extends Mock implements MyFollowersDao {}

class _FakeContactList extends Fake implements ContactList {}

void main() {
  group('FollowRepository contact-list freshness (#8266)', () {
    late _MockNostrClient mockNostrClient;
    late FakeCacheDao cacheDao;
    late List<Event> Function(int kind) getCachedEventsByKind;
    late StreamController<Event> liveContactLists;

    const owner =
        'a1b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012';
    const alice =
        'b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012a1';
    const bob =
        'c3d4e5f6789012345678901234567890abcdef1234567890123456789012ab12';
    const carol =
        'd4e5f6789012345678901234567890abcdef1234567890123456789012ab12c3';
    const dave =
        'e5f6789012345678901234567890abcdef1234567890123456789012ab12c3d4';

    Event contactList({
      required int createdAt,
      required List<String> follows,
      String content = '',
    }) => Event(
      owner,
      EventKind.contactList,
      follows.map((p) => ['p', p]).toList(),
      content,
      createdAt: createdAt,
    );

    FollowRepository buildRepository({
      MyFollowersDao? followersDao,
      bool Function()? isOnline,
      QueueOfflineFollowCallback? queueOfflineAction,
      bool? Function()? hasPendingOfflineFollowActions,
    }) => FollowRepository(
      nostrClient: mockNostrClient,
      myFollowersDao: followersDao,
      isOnline: isOnline,
      queueOfflineAction: queueOfflineAction,
      hasPendingOfflineFollowActions: hasPendingOfflineFollowActions,
      isCacheInitialized: () => true,
      getCachedEventsByKind: (kind) => getCachedEventsByKind(kind),
      cacheUserEvent: (_) {},
      indexerRelayUrls: const [],
    );

    void stubOwnFollowingRead(QueryResult Function() result) {
      when(
        () => mockNostrClient.readEvents(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((_) async => result());
    }

    setUpAll(() {
      registerFallbackValue(_MockEvent());
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(_FakeContactList());
    });

    setUp(() async {
      cacheDao = FakeCacheDao();
      await CacheSync.init(dao: cacheDao);

      mockNostrClient = _MockNostrClient();
      getCachedEventsByKind = (_) => [];
      liveContactLists = StreamController<Event>.broadcast();
      addTearDown(liveContactLists.close);

      when(() => mockNostrClient.hasKeys).thenReturn(true);
      when(() => mockNostrClient.publicKey).thenReturn(owner);
      when(
        () => mockNostrClient.resolvePublicKey(),
      ).thenAnswer((_) async => owner);
      when(
        () => mockNostrClient.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
          relayTypes: any(named: 'relayTypes'),
          sendAfterAuth: any(named: 'sendAfterAuth'),
          onEose: any(named: 'onEose'),
        ),
      ).thenAnswer(
        (invocation) => invocation.namedArguments[#subscriptionId] == null
            ? const Stream<Event>.empty()
            : liveContactLists.stream,
      );
      when(() => mockNostrClient.unsubscribe(any())).thenAnswer((_) async {});
    });

    test('a cache-enabled feed refresh never confirms membership', () async {
      SharedPreferences.setMockInitialValues({});
      final remote = contactList(createdAt: 1000, follows: [alice, bob]);
      final repository = buildRepository();
      addTearDown(repository.dispose);
      await repository.initialize();
      when(
        () => mockNostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (events: [remote], timedOut: false, noRelays: false),
      );

      expect(await repository.refreshFollowingForFeed(), isTrue);
      expect(repository.followingPubkeys, [alice, bob]);
      expect(repository.confirmedFollowingSnapshot, isNull);

      liveContactLists.add(remote);
      await pumpEventQueue();
      expect(repository.confirmedFollowingSnapshot?.eventId, remote.id);
    });

    test(
      'confirmation emits for unchanged cached membership and excludes optimistic edits',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          'following_list_$owner': FollowingCacheRecord(
            pubkeys: [alice, bob],
            createdAt: remote.createdAt,
            eventId: remote.id,
          ).encode(),
        });
        final repository = buildRepository();
        addTearDown(repository.dispose);
        await repository.initialize();
        expect(repository.confirmedFollowingSnapshot, isNull);
        final confirmations = <ConfirmedFollowingSnapshot?>[];
        final subscription = repository.confirmedFollowingStream.listen(
          confirmations.add,
        );
        addTearDown(subscription.cancel);
        liveContactLists.add(remote);
        await pumpEventQueue();
        final confirmed = repository.confirmedFollowingSnapshot!;
        expect(confirmed.ownerPubkey, owner);
        expect(confirmed.eventId, remote.id);
        expect(confirmed.pubkeys, [alice, bob]);
        expect(
          confirmations.whereType<ConfirmedFollowingSnapshot>(),
          isNotEmpty,
        );
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: [remote], timedOut: false, noRelays: false),
        );
        final sent = Completer<Event?>();
        when(
          () => mockNostrClient.sendContactList(any(), any()),
        ).thenAnswer((_) => sent.future);
        final unfollow = repository.unfollow(bob);
        await pumpEventQueue();
        expect(repository.followingPubkeys, [alice]);
        expect(repository.confirmedFollowingSnapshot!.pubkeys, [alice, bob]);
        final failed = expectLater(unfollow, throwsA(isA<StateError>()));
        sent.completeError(StateError('sandbox publish refused'));
        await failed;
        expect(repository.followingPubkeys, contains(bob));
        expect(repository.confirmedFollowingSnapshot!.pubkeys, [alice, bob]);
      },
    );

    for (final (unfollow, subscriptionFirst) in [
      (false, false),
      (true, false),
      (false, true),
      (true, true),
    ]) {
      test(
        'own Following keeps a withheld ${unfollow ? 'unfollow' : 'follow'} '
        'across a new mount, ${subscriptionFirst ? 'subscription' : 'refresh'} '
        'first',
        () async {
          SharedPreferences.setMockInitialValues({
            'following_list_$owner':
                '{"v":2,"created_at":1000,'
                '"id":"${'a' * 64}","pubkeys":["$alice"]}',
          });
          var remote = contactList(createdAt: 1000, follows: [alice]);
          when(
            () => mockNostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer(
            (_) async => (
              events: [remote],
              timedOut: remote.createdAt == 1000,
              noRelays: false,
            ),
          );
          stubOwnFollowingRead(
            () => QueryResult(
              events: [remote],
              endedBy: remote.createdAt == 1000
                  ? QueryEnd.deadline
                  : QueryEnd.complete,
              answeredNetworkRelayCount: 1,
            ),
          );
          // The independent relay view has not received the withheld edit.
          when(() => mockNostrClient.queryEvents(any())).thenAnswer(
            (_) async => [
              contactList(createdAt: 1000, follows: [alice]),
            ],
          );
          final repository = buildRepository();
          addTearDown(repository.dispose);
          await repository.initialize();
          if (unfollow) {
            await repository.unfollow(alice);
          } else {
            expect(
              await repository.followWithResult(bob),
              FollowOutcome.queued,
            );
          }
          final observed = <List<String>>[];
          final subscription = repository.followingStream.listen(observed.add);
          addTearDown(subscription.cancel);

          for (var mount = 0; mount < 2; mount++) {
            // Another device follows Carol before this device can publish.
            if (mount == 1) {
              remote = contactList(createdAt: 2000, follows: [alice, carol]);
              if (subscriptionFirst) {
                liveContactLists.add(remote);
                await pumpEventQueue();
              }
            }
            final expected = [
              if (!unfollow) alice,
              if (mount == 1) carol,
              if (!unfollow) bob,
            ];
            final results = await repository.watchMyFollowingCached().toList();
            expect(results, isNotEmpty);
            for (final result in results) {
              expect(result.data.pubkeys, expected);
              expect(result.data.count, expected.length);
              expect(result.isLive, mount == 1);
            }
          }
          expect(observed, hasLength(2));
          expect(
            observed.map((pubkeys) => pubkeys.contains(unfollow ? alice : bob)),
            everyElement(!unfollow),
          );
          verifyNever(
            () => mockNostrClient.sendContactList(
              any(),
              any(),
              tempRelays: any(named: 'tempRelays'),
              targetRelays: any(named: 'targetRelays'),
            ),
          );
        },
      );
    }

    test(
      'own Following keeps a newer cross-device unfollow on offline startup',
      () async {
        SharedPreferences.setMockInitialValues({
          'following_list_$owner':
              '{"v":2,"created_at":1000,'
              '"id":"${'a' * 64}","pubkeys":["$alice","$bob"]}',
        });
        final repository = buildRepository();
        addTearDown(repository.dispose);
        await repository.initialize();
        stubOwnFollowingRead(
          () => QueryResult(
            events: [
              contactList(createdAt: 2000, follows: [alice]),
            ],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
          ),
        );

        final results = await repository.watchMyFollowingCached().toList();
        expect(results.last.isLive, isTrue);
        expect(results.last.data.pubkeys, [alice]);
        expect(repository.followingPubkeys, [alice]);
        final cached = await CacheSync.read<FollowingSnapshot>(
          key: '$owner:my_following',
          fromJson: FollowingSnapshot.fromJson,
        );
        expect(cached?.pubkeys, [alice]);

        await repository.dispose();
        final reopened = buildRepository();
        addTearDown(reopened.dispose);
        // The startup relay subscription has no events while offline.
        await reopened.initialize();
        expect(reopened.followingPubkeys, [alice]);
      },
    );

    test(
      'own Following compares relay results with the saved contact list',
      () async {
        final prefsJson =
            '{"v":2,"created_at":2000,'
            '"id":"${'a' * 64}","pubkeys":["$alice","$bob"]}';
        SharedPreferences.setMockInitialValues({
          'following_list_$owner': prefsJson,
        });
        final followersDao = _MockMyFollowersDao();
        final followerRead =
            Completer<List<({String pubkey, int? followedAt})>>();
        when(() => followersDao.followersOf(owner)).thenAnswer(
          (_) => followerRead.future,
        );
        final repository = buildRepository(followersDao: followersDao);
        addTearDown(repository.dispose);
        final initialization = repository.initialize();
        addTearDown(() async {
          followerRead.complete([]);
          await initialization;
        });
        stubOwnFollowingRead(
          () => QueryResult(
            events: [
              contactList(createdAt: 1000, follows: [alice]),
            ],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
          ),
        );

        final result = await repository.watchMyFollowingCached().single;
        final prefs = await SharedPreferences.getInstance();

        expect(result.data.pubkeys, [alice, bob]);
        expect(prefs.getString('following_list_$owner'), prefsJson);
      },
    );

    test(
      'own Following does not confirm an unfollow from a partial read',
      () async {
        SharedPreferences.setMockInitialValues({
          'following_list_$owner':
              '{"v":2,"created_at":1000,'
              '"id":"${'a' * 64}","pubkeys":["$alice","$bob"]}',
        });
        final repository = buildRepository();
        addTearDown(repository.dispose);
        await repository.initialize();
        final confirmed = <String>[];
        final subscription = repository.confirmedUnfollowStream.listen(
          confirmed.add,
        );
        addTearDown(subscription.cancel);
        var relayUnsent = true;
        stubOwnFollowingRead(
          () => QueryResult(
            events: [
              contactList(createdAt: 2000, follows: [alice]),
            ],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
            unsentNetworkRelayCount: relayUnsent ? 1 : 0,
          ),
        );

        final partial = await repository.watchMyFollowingCached().single;
        expect(partial.isLive, isFalse);
        expect(partial.data.pubkeys, [alice, bob]);
        expect(confirmed, isEmpty);

        relayUnsent = false;
        final conclusive = await repository.watchMyFollowingCached().single;
        expect(conclusive.isLive, isTrue);
        expect(conclusive.data.pubkeys, [alice]);
        expect(confirmed, [bob]);
      },
    );

    test('the feed can still use follows from a partial read', () async {
      final repository = buildRepository();
      addTearDown(repository.dispose);
      when(
        () => mockNostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (
          events: [
            contactList(createdAt: 2000, follows: [alice]),
          ],
          timedOut: true,
          noRelays: false,
        ),
      );

      expect(await repository.refreshFollowingForFeed(), isFalse);
      expect(repository.followingPubkeys, [alice]);
    });

    test('own Following emits one row per followed pubkey', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = buildRepository();
      addTearDown(repository.dispose);
      stubOwnFollowingRead(
        () => QueryResult(
          events: [
            contactList(createdAt: 2000, follows: [alice, bob, alice]),
          ],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );

      final result = await repository.watchMyFollowingCached().single;

      expect(result.data.pubkeys, [alice, bob]);
      expect(result.data.count, 2);
    });

    // The live shape. `cacheUserEvent` is called only from
    // `_broadcastContactList`, so PersonalEventCache holds the last event THIS
    // device published. A cross-device unfollow arrives over the subscription,
    // which writes LocalStorage only. So on the next cold start PEC is
    // older-and-longer while LocalStorage is newer-and-shorter, and a p-tag
    // count comparison picks the wrong one.
    test('a newer, shorter LocalStorage list survives an older, longer '
        'PersonalEventCache event', () async {
      SharedPreferences.setMockInitialValues({
        'following_list_$owner':
            '{"v":2,"created_at":2000,'
            '"id":"${'b' * 64}","pubkeys":["$alice"]}',
      });
      // Older event this device published before the unfollow happened.
      getCachedEventsByKind = (kind) => kind == EventKind.contactList
          ? [
              contactList(createdAt: 1000, follows: [alice, bob, carol]),
            ]
          : [];

      final repository = buildRepository();
      addTearDown(repository.dispose);
      await repository.initialize();

      expect(
        repository.followingPubkeys,
        [alice],
        reason: 'created_at 2000 beats created_at 1000, regardless of length',
      );
    });

    // The direction the issue describes.
    test('a newer, shorter PersonalEventCache event replaces an older '
        'LocalStorage list', () async {
      SharedPreferences.setMockInitialValues({
        'following_list_$owner':
            '{"v":2,"created_at":1000,'
            '"id":"${'a' * 64}","pubkeys":["$alice","$bob","$carol"]}',
      });
      getCachedEventsByKind = (kind) => kind == EventKind.contactList
          ? [
              contactList(createdAt: 2000, follows: [alice]),
            ]
          : [];

      final repository = buildRepository();
      addTearDown(repository.dispose);
      await repository.initialize();

      expect(
        repository.followingPubkeys,
        [alice],
        reason: 'a legitimate unfollow must not be undone by p-tag counting',
      );
    });

    // Chardot: "include backward-compatible migration from the existing bare
    // pubkey-array cache". A v1 record carries no timestamp, so its freshness
    // is unknowable and any timestamped event outranks it.
    test('a legacy bare-array cache loses to any timestamped event', () async {
      SharedPreferences.setMockInitialValues({
        'following_list_$owner': '["$alice","$bob","$carol"]',
      });
      getCachedEventsByKind = (kind) => kind == EventKind.contactList
          ? [
              contactList(createdAt: 1000, follows: [alice]),
            ]
          : [];

      final repository = buildRepository();
      addTearDown(repository.dispose);
      await repository.initialize();

      expect(repository.followingPubkeys, [alice]);
    });

    // The chain that turns a wrong hydration base into published data loss.
    // #8267 made `_broadcastContactList` read the authoritative kind 3 before
    // publishing, but that read only fills `_currentUserContactListEvent`
    // (which supplies `content`). The `p` tags still come from
    // `_publishableFollows()` -> `_followingPubkeys`. So a stale-but-longer
    // hydration is what gets republished, and the unfollows come back.
    test('a follow does not republish follows the newest known event '
        'had already dropped', () async {
      SharedPreferences.setMockInitialValues({
        'following_list_$owner':
            '{"v":2,"created_at":2000,'
            '"id":"${'b' * 64}","pubkeys":["$alice"]}',
      });
      getCachedEventsByKind = (kind) => kind == EventKind.contactList
          ? [
              contactList(createdAt: 1000, follows: [alice, bob, carol]),
            ]
          : [];

      // The relay holds the authoritative post-unfollow list.
      final authoritative = contactList(createdAt: 2000, follows: [alice]);
      when(
        () => mockNostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (
          events: <Event>[authoritative],
          timedOut: false,
          noRelays: false,
        ),
      );

      final published = <List<String>>[];
      when(
        () => mockNostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((invocation) async {
        final list = invocation.positionalArguments[0] as ContactList;
        published.add(
          list
              .toJson()
              .where((t) => t.isNotEmpty && t[0] == 'p')
              .map((t) => t[1])
              .toList(),
        );
        return contactList(
          createdAt: 3000,
          follows: published.last,
        );
      });

      final repository = buildRepository();
      addTearDown(repository.dispose);
      await repository.initialize();
      await repository.follow(dave);

      expect(published, hasLength(1));
      expect(
        published.single..sort(),
        [alice, dave]..sort(),
        reason:
            'bob and carol were unfollowed on another device; a follow '
            'must not resurrect them on the relay',
      );
    });

    test('an unreadable cached record is ignored rather than parsed', () async {
      SharedPreferences.setMockInitialValues({
        'following_list_$owner': '42',
      });

      final repository = buildRepository();
      addTearDown(repository.dispose);
      await repository.initialize();

      expect(repository.followingPubkeys, isEmpty);
    });

    // The other device made the same follow first. Re-applying the pending
    // change must not double-add it, and must not claim in the log that it
    // changed anything.
    test('a pending follow the newest event already has is a no-op', () async {
      SharedPreferences.setMockInitialValues({
        'following_list_$owner':
            '{"v":2,"created_at":1000,'
            '"id":"${'a' * 64}","pubkeys":["$alice"]}',
      });

      when(
        () => mockNostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => (
          events: <Event>[
            contactList(createdAt: 2000, follows: [alice, bob]),
          ],
          timedOut: false,
          noRelays: false,
        ),
      );

      final published = <List<String>>[];
      when(
        () => mockNostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((invocation) async {
        final list = invocation.positionalArguments[0] as ContactList;
        published.add(
          list
              .toJson()
              .where((t) => t.isNotEmpty && t[0] == 'p')
              .map((t) => t[1])
              .toList(),
        );
        return contactList(createdAt: 3000, follows: published.last);
      });

      final repository = buildRepository();
      addTearDown(repository.dispose);
      await repository.initialize();
      await repository.follow(bob);

      expect(repository.followingPubkeys, [alice, bob]);
      expect(published.single, [alice, bob]);
    });

    // The pre-publish read has two jobs: decide whose list wins, and supply
    // `content` for the event about to be published. They are different
    // questions. When LocalStorage already names the very event the relay
    // returns, the list is not adopted — correctly, it is the same list — but
    // `content` must still come from that event, or the publish sends `''`
    // over the user's NIP-02 relay list. That is #8265's data loss, through a
    // different door.
    test('content survives when the read returns the event LocalStorage '
        'already names', () async {
      final existing = Event(
        owner,
        EventKind.contactList,
        [
          ['p', alice],
        ],
        '{"wss://relay.example":{"read":true,"write":true}}',
        createdAt: 2000,
      );

      SharedPreferences.setMockInitialValues({
        'following_list_$owner':
            '{"v":2,"created_at":2000,'
            '"id":"${existing.id}","pubkeys":["$alice"]}',
      });

      when(
        () => mockNostrClient.queryEventsDetailed(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async =>
            (events: <Event>[existing], timedOut: false, noRelays: false),
      );

      final publishedContent = <String>[];
      when(
        () => mockNostrClient.sendContactList(
          any(),
          any(),
          tempRelays: any(named: 'tempRelays'),
          targetRelays: any(named: 'targetRelays'),
        ),
      ).thenAnswer((invocation) async {
        publishedContent.add(invocation.positionalArguments[1] as String);
        return contactList(createdAt: 3000, follows: [alice, bob]);
      });

      final repository = buildRepository();
      addTearDown(repository.dispose);
      await repository.initialize();
      await repository.follow(bob);

      expect(
        publishedContent.single,
        existing.content,
        reason:
            'NIP-02 kind 3 content carries the relay list; publishing an '
            'empty string over it is the #8265 wipe',
      );
    });

    // An offline follow persists the list *plus* the provenance of the base it
    // was applied to, so the record names an event whose tags it no longer
    // matches. That is deliberate: the record means "at least as fresh as this
    // event", which is what ordering needs. The queued follow must therefore
    // survive a restart rather than being overwritten by the very event it was
    // built on.
    test(
      'an offline follow survives a restart against its own base event',
      () async {
        final base = contactList(createdAt: 2000, follows: [alice]);
        SharedPreferences.setMockInitialValues({
          'following_list_$owner':
              '{"v":2,"created_at":2000,'
              '"id":"${base.id}","pubkeys":["$alice","$bob"]}',
        });
        getCachedEventsByKind = (kind) =>
            kind == EventKind.contactList ? [base] : [];

        final repository = buildRepository();
        addTearDown(repository.dispose);
        await repository.initialize();

        expect(
          repository.followingPubkeys,
          [alice, bob],
          reason:
              'the cached event ties on created_at and id, so it must not '
              'displace the list that already carries the queued follow',
        );
      },
    );

    test(
      'a personal cache loaded during offline replay keeps the in-flight edit',
      () async {
        SharedPreferences.setMockInitialValues({});
        final newer = contactList(createdAt: 2000, follows: [alice, carol]);
        getCachedEventsByKind = (_) => [newer];
        final readStarted = Completer<void>();
        final releaseRead = Completer<void>();
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((_) async {
          readStarted.complete();
          await releaseRead.future;
          return (events: <Event>[], timedOut: true, noRelays: false);
        });
        final repository = buildRepository();
        addTearDown(repository.dispose);
        final replay = repository.executeFollowAction(bob);
        await readStarted.future;
        await repository.initialize();
        releaseRead.complete();
        await replay;

        expect(repository.followingPubkeys, [alice, carol, bob]);
        expect(repository.hasPendingContactListChange, isTrue);
      },
    );

    for (final follow in [true, false]) {
      test(
        'offline ${follow ? 'follow' : 'unfollow'} replay keeps its edit '
        'when a newer event arrives during a timed-out read after restart',
        () async {
          final old = contactList(
            createdAt: 1000,
            follows: [alice, if (!follow) bob],
          );
          final key = FollowingCacheRecord.storageKey(owner);
          SharedPreferences.setMockInitialValues({
            key: FollowingCacheRecord(
              pubkeys: [alice, if (follow) bob],
              createdAt: old.createdAt,
              eventId: old.id,
            ).encode(),
          });
          final newer = contactList(
            createdAt: 2000,
            follows: [alice, if (!follow) bob, carol],
          );
          when(
            () => mockNostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer(
            (_) async => (events: [newer], timedOut: true, noRelays: false),
          );
          final repository = buildRepository();
          addTearDown(repository.dispose);
          await repository.initialize();

          if (follow) {
            await repository.executeFollowAction(bob);
          } else {
            await repository.executeUnfollowAction(bob);
          }

          final prefs = await SharedPreferences.getInstance();
          final saved = FollowingCacheRecord.decode(prefs.getString(key)!);
          expect(saved.pubkeys, [alice, carol, if (follow) bob]);
          expect(saved.broadcastPending, isTrue);
          expect(follow ? saved.pendingAdded : saved.pendingRemoved, [bob]);
        },
      );
    }

    test(
      'a newer cache already missing a withheld unfollow does not confirm '
      'it twice when the retry publishes',
      () async {
        final old = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice],
            createdAt: old.createdAt,
            eventId: old.id,
            broadcastPending: true,
            pendingRemoved: [bob],
          ).encode(),
        });
        final newer = contactList(createdAt: 2000, follows: [alice, carol]);
        getCachedEventsByKind = (_) => [newer];
        final repository = buildRepository(isOnline: () => false);
        addTearDown(repository.dispose);
        final confirmations = <String>[];
        final sub = repository.confirmedUnfollowStream.listen(
          confirmations.add,
        );
        addTearDown(sub.cancel);
        await repository.initialize();
        expect(confirmations, isEmpty);

        when(
          () => mockNostrClient.sendContactList(any(), any()),
        ).thenAnswer(
          (_) async => contactList(createdAt: 3000, follows: [alice, carol]),
        );
        expect(await repository.retryPendingContactListBroadcast(), isTrue);
        expect(confirmations, [bob]);
      },
    );

    for (final offlineReplay in [false, true]) {
      test(
        '${offlineReplay ? 'queued' : 'direct'} retry confirms a restored '
        'unfollow once when a newer read also omits the target',
        () async {
          final old = contactList(createdAt: 1000, follows: [alice, bob]);
          SharedPreferences.setMockInitialValues({
            FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
              pubkeys: [alice],
              createdAt: old.createdAt,
              eventId: old.id,
              broadcastPending: true,
              pendingRemoved: [bob],
            ).encode(),
          });
          final newer = contactList(createdAt: 2000, follows: [alice, carol]);
          when(
            () => mockNostrClient.queryEventsDetailed(
              any(),
              requireAllRelaysSettled: true,
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer(
            (_) async => (events: [newer], timedOut: false, noRelays: false),
          );
          final published = contactList(
            createdAt: 3000,
            follows: [alice, carol],
          );
          when(
            () => mockNostrClient.sendContactList(any(), any()),
          ).thenAnswer((_) async => published);
          var online = false;
          final repository = buildRepository(isOnline: () => online);
          addTearDown(repository.dispose);
          await repository.initialize();
          final confirmations = <String>[];
          final sub = repository.confirmedUnfollowStream.listen(
            confirmations.add,
          );
          addTearDown(sub.cancel);

          online = true;
          if (offlineReplay) {
            await repository.executeUnfollowAction(bob);
          } else {
            await repository.unfollow(bob);
          }

          expect(confirmations, [bob]);
          expect(repository.followingPubkeys, [alice, carol]);
          expect(repository.hasPendingContactListChange, isFalse);
        },
      );
    }

    test(
      'a confirmed own-list refresh allows retry even before the queue loads',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice],
            createdAt: remote.createdAt,
            eventId: remote.id,
          ).encode(),
        });
        stubOwnFollowingRead(
          () => QueryResult(
            events: [remote],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
          ),
        );
        final repository = buildRepository(
          hasPendingOfflineFollowActions: () => null,
        );
        addTearDown(repository.dispose);
        await repository.initialize();
        await repository.watchMyFollowingCached().drain<void>();
        expect(repository.followingPubkeys, [alice]);
        expect(repository.confirmedFollowingSnapshot?.pubkeys, [alice, bob]);

        final published = contactList(createdAt: 2000, follows: [alice]);
        when(
          () => mockNostrClient.sendContactList(any(), any()),
        ).thenAnswer((_) async => published);
        await repository.unfollow(bob);

        expect(repository.confirmedFollowingSnapshot?.eventId, published.id);
        expect(repository.confirmedFollowingSnapshot?.pubkeys, [alice]);
      },
    );

    test(
      'a withheld unfollow persists across restart and auto-publishes once '
      'relays answer',
      () async {
        final initial = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice, bob],
            createdAt: initial.createdAt,
            eventId: initial.id,
          ).encode(),
        });

        // Pre-broadcast read times out so the unfollow is withheld.
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: true, noRelays: false),
        );

        final firstSession = buildRepository();
        addTearDown(firstSession.dispose);
        await firstSession.initialize();
        await firstSession.unfollow(bob);

        expect(firstSession.followingPubkeys, [alice]);
        expect(firstSession.hasPendingContactListChange, isTrue);

        final prefs = await SharedPreferences.getInstance();
        final savedAfterWithheld = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(owner))!,
        );
        expect(savedAfterWithheld.broadcastPending, isTrue);
        expect(savedAfterWithheld.pendingRemoved, [bob]);
        expect(savedAfterWithheld.pubkeys, [alice]);

        await firstSession.dispose();

        // Next session: relays are healthy again and still hold the old event.
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async =>
              (events: <Event>[initial], timedOut: false, noRelays: false),
        );
        final publishedLists = <List<String>>[];
        final publishedEvent = contactList(createdAt: 2000, follows: [alice]);
        when(
          () => mockNostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((invocation) async {
          final list = invocation.positionalArguments[0] as ContactList;
          publishedLists.add(
            list
                .toJson()
                .where((t) => t.isNotEmpty && t[0] == 'p')
                .map((t) => t[1])
                .toList(),
          );
          return publishedEvent;
        });

        final secondSession = buildRepository();
        addTearDown(secondSession.dispose);
        final confirmedUnfollows = <String>[];
        final sub = secondSession.confirmedUnfollowStream.listen(
          confirmedUnfollows.add,
        );
        addTearDown(sub.cancel);

        await secondSession.initialize();
        await pumpEventQueue();

        expect(publishedLists, [
          [alice],
        ]);
        expect(secondSession.followingPubkeys, [alice]);
        expect(secondSession.hasPendingContactListChange, isFalse);
        expect(confirmedUnfollows, [bob]);

        final savedAfterPublish = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(owner))!,
        );
        expect(savedAfterPublish.broadcastPending, isFalse);
        expect(savedAfterPublish.createdAt, publishedEvent.createdAt);
        expect(savedAfterPublish.eventId, publishedEvent.id);
        expect(savedAfterPublish.pubkeys, [alice]);
      },
    );

    test(
      'a persisted withheld unfollow survives a newer cross-device kind 3 '
      'across restart and publishes cleanly on retry',
      () async {
        final initial = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice],
            createdAt: initial.createdAt,
            eventId: initial.id,
            broadcastPending: true,
            pendingRemoved: [bob],
          ).encode(),
        });

        var online = false;
        final repository = buildRepository(isOnline: () => online);
        addTearDown(repository.dispose);
        final confirmedUnfollows = <String>[];
        final sub = repository.confirmedUnfollowStream.listen(
          confirmedUnfollows.add,
        );
        addTearDown(sub.cancel);

        await repository.initialize();
        expect(repository.followingPubkeys, [alice]);
        expect(repository.hasPendingContactListChange, isTrue);

        // Another device followed Carol while this device was closed; Bob is
        // still on the remote list, but the persisted withheld unfollow keeps
        // Bob removed on top of the newer base.
        final newerRemote = contactList(
          createdAt: 2000,
          follows: [alice, bob, carol],
        );
        liveContactLists.add(newerRemote);
        await pumpEventQueue();

        expect(repository.followingPubkeys, [alice, carol]);
        expect(repository.hasPendingContactListChange, isTrue);
        expect(confirmedUnfollows, isEmpty);

        // Come online and flush the pending broadcast.
        online = true;
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async =>
              (events: <Event>[newerRemote], timedOut: false, noRelays: false),
        );
        final publishedLists = <List<String>>[];
        final publishedEvent = contactList(
          createdAt: 3000,
          follows: [alice, carol],
        );
        when(
          () => mockNostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((invocation) async {
          final list = invocation.positionalArguments[0] as ContactList;
          publishedLists.add(
            list
                .toJson()
                .where((t) => t.isNotEmpty && t[0] == 'p')
                .map((t) => t[1])
                .toList(),
          );
          return publishedEvent;
        });

        expect(await repository.retryPendingContactListBroadcast(), isTrue);
        expect(publishedLists, [
          [alice, carol],
        ]);
        expect(confirmedUnfollows, [bob]);
        expect(repository.hasPendingContactListChange, isFalse);

        final prefs = await SharedPreferences.getInstance();
        final saved = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(owner))!,
        );
        expect(saved.broadcastPending, isFalse);
        expect(saved.createdAt, publishedEvent.createdAt);
        expect(saved.eventId, publishedEvent.id);
        expect(saved.pubkeys, [alice, carol]);
      },
    );

    test(
      'self-heals an orphaned legacy cache when the relay kind 3 has matching '
      'provenance and the offline queue has no pending follow actions',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice],
            createdAt: remote.createdAt,
            eventId: remote.id,
          ).encode(),
        });

        final repository = buildRepository(
          hasPendingOfflineFollowActions: () => false,
        );
        addTearDown(repository.dispose);
        await repository.initialize();
        expect(repository.followingPubkeys, [alice]);

        liveContactLists.add(remote);
        await pumpEventQueue();

        expect(repository.followingPubkeys, [alice, bob]);
        expect(repository.isFollowingSettledByRelay, isTrue);

        final prefs = await SharedPreferences.getInstance();
        final saved = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(owner))!,
        );
        expect(saved.pubkeys, [alice, bob]);
      },
    );

    test(
      'keeps cached divergence intact when the offline queue still holds a '
      'pending follow action or has not loaded yet',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        for (final queueState in [true, null]) {
          SharedPreferences.setMockInitialValues({
            FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
              pubkeys: [alice],
              createdAt: remote.createdAt,
              eventId: remote.id,
            ).encode(),
          });

          final repository = buildRepository(
            hasPendingOfflineFollowActions: () => queueState,
          );
          addTearDown(repository.dispose);
          await repository.initialize();

          liveContactLists.add(remote);
          await pumpEventQueue();

          expect(
            repository.followingPubkeys,
            [alice],
            reason:
                'queueState=$queueState must not overwrite local optimistic '
                'state',
          );
          await repository.dispose();
        }
      },
    );

    test(
      'unfollow broadcasts when local cache omits the account but the '
      'confirmed relay kind 3 still follows them',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice],
            createdAt: remote.createdAt,
            eventId: remote.id,
          ).encode(),
        });

        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async =>
              (events: <Event>[remote], timedOut: false, noRelays: false),
        );
        final publishedLists = <List<String>>[];
        final publishedEvent = contactList(createdAt: 2000, follows: [alice]);
        when(
          () => mockNostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((invocation) async {
          final list = invocation.positionalArguments[0] as ContactList;
          publishedLists.add(
            list
                .toJson()
                .where((t) => t.isNotEmpty && t[0] == 'p')
                .map((t) => t[1])
                .toList(),
          );
          return publishedEvent;
        });

        final repository = buildRepository();
        addTearDown(repository.dispose);
        final confirmedUnfollows = <String>[];
        final sub = repository.confirmedUnfollowStream.listen(
          confirmedUnfollows.add,
        );
        addTearDown(sub.cancel);

        await repository.initialize();
        liveContactLists.add(remote);
        await pumpEventQueue();

        expect(repository.followingPubkeys, [alice]);
        expect(repository.confirmedFollowingSnapshot?.pubkeys, [alice, bob]);

        await repository.unfollow(bob);

        expect(publishedLists, [
          [alice],
        ]);
        expect(confirmedUnfollows, [bob]);
        expect(repository.isFollowingSettledByRelay, isTrue);
      },
    );

    test(
      'retrying unfollow directly after a withheld unfollow publishes and '
      'confirms the unfollow once',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice, bob],
            createdAt: remote.createdAt,
            eventId: remote.id,
          ).encode(),
        });

        var timedOut = true;
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (
            events: timedOut ? <Event>[] : <Event>[remote],
            timedOut: timedOut,
            noRelays: false,
          ),
        );
        final publishedEvent = contactList(createdAt: 2000, follows: [alice]);
        when(
          () => mockNostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => publishedEvent);

        final repository = buildRepository();
        addTearDown(repository.dispose);
        final confirmedUnfollows = <String>[];
        final sub = repository.confirmedUnfollowStream.listen(
          confirmedUnfollows.add,
        );
        addTearDown(sub.cancel);

        await repository.initialize();
        await repository.unfollow(bob);
        expect(repository.hasPendingContactListChange, isTrue);
        expect(confirmedUnfollows, isEmpty);

        timedOut = false;
        await repository.unfollow(bob);

        expect(repository.hasPendingContactListChange, isFalse);
        expect(confirmedUnfollows, [bob]);
        verify(
          () => mockNostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).called(1);
      },
    );

    test(
      'a withheld executeFollowAction records pending_added and preserves '
      'the follow over a newer cross-device kind 3',
      () async {
        final initial = contactList(createdAt: 1000, follows: [alice]);
        // Simulate restart after an offline follow: LocalStorage already
        // contains bob at the old provenance.
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice, bob],
            createdAt: initial.createdAt,
            eventId: initial.id,
          ).encode(),
        });

        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: <Event>[], timedOut: true, noRelays: false),
        );

        final repository = buildRepository();
        addTearDown(repository.dispose);
        await repository.initialize();

        await repository.executeFollowAction(bob);

        final prefs = await SharedPreferences.getInstance();
        final saved = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(owner))!,
        );
        expect(saved.broadcastPending, isTrue);
        expect(saved.pendingAdded, [bob]);

        // A newer cross-device event without bob must still keep bob pending.
        liveContactLists.add(
          contactList(createdAt: 2000, follows: [alice, carol]),
        );
        await pumpEventQueue();
        expect(repository.followingPubkeys, [alice, carol, bob]);
      },
    );

    test(
      'a repeated offline unfollow does not queue a duplicate action when '
      'the relay still holds the account',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice, bob],
            createdAt: remote.createdAt,
            eventId: remote.id,
          ).encode(),
        });

        var queuedCalls = 0;
        final repository = buildRepository(
          isOnline: () => false,
          queueOfflineAction: ({required isFollow, required pubkey}) async {
            queuedCalls++;
            return true;
          },
        );
        addTearDown(repository.dispose);
        await repository.initialize();
        liveContactLists.add(remote);
        await pumpEventQueue();

        await repository.unfollow(bob);
        await repository.unfollow(bob);

        expect(queuedCalls, 1);
      },
    );

    test(
      'a failed direct retry of a withheld unfollow keeps the unfollow '
      'pending confirmation until a later retry succeeds',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice, bob],
            createdAt: remote.createdAt,
            eventId: remote.id,
          ).encode(),
        });

        var timedOut = true;
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (
            events: timedOut ? <Event>[] : <Event>[remote],
            timedOut: timedOut,
            noRelays: false,
          ),
        );
        when(
          () => mockNostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => null);

        final repository = buildRepository();
        addTearDown(repository.dispose);
        final confirmedUnfollows = <String>[];
        final sub = repository.confirmedUnfollowStream.listen(
          confirmedUnfollows.add,
        );
        addTearDown(sub.cancel);

        await repository.initialize();
        await repository.unfollow(bob);
        expect(confirmedUnfollows, isEmpty);

        // Retry directly, but publish fails: bob stays withheld.
        timedOut = false;
        await expectLater(repository.unfollow(bob), throwsException);
        expect(confirmedUnfollows, isEmpty);

        // Next retry succeeds and emits the confirmed unfollow.
        final publishedEvent = contactList(createdAt: 2000, follows: [alice]);
        when(
          () => mockNostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => publishedEvent);

        expect(await repository.retryPendingContactListBroadcast(), isTrue);
        expect(confirmedUnfollows, [bob]);
      },
    );

    test(
      'own Following refresh self-heals an orphaned legacy cache when the '
      'offline queue confirms no pending follow actions',
      () async {
        final remote = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice],
            createdAt: remote.createdAt,
            eventId: remote.id,
          ).encode(),
        });
        stubOwnFollowingRead(
          () => QueryResult(
            events: [remote],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
          ),
        );

        final repository = buildRepository(
          hasPendingOfflineFollowActions: () => false,
        );
        addTearDown(repository.dispose);
        await repository.initialize();

        final results = await repository.watchMyFollowingCached().toList();
        expect(results.last.isLive, isTrue);
        expect(results.last.data.pubkeys, [alice, bob]);
        expect(repository.followingPubkeys, [alice, bob]);

        final prefs = await SharedPreferences.getInstance();
        final saved = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(owner))!,
        );
        expect(saved.pubkeys, [alice, bob]);
      },
    );

    test(
      'preserves a persisted withheld follow and unfollow when '
      'PersonalEventCache outranks a null-provenance LocalStorage record',
      () async {
        final personalEvent = contactList(
          createdAt: 1000,
          follows: [alice, bob],
        );

        // Case 1: withheld follow on top of null-provenance record.
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice, carol],
            broadcastPending: true,
            pendingAdded: [carol],
          ).encode(),
        });
        getCachedEventsByKind = (kind) =>
            kind == EventKind.contactList ? [personalEvent] : [];

        final followRepo = buildRepository(isOnline: () => false);
        addTearDown(followRepo.dispose);
        await followRepo.initialize();

        expect(followRepo.followingPubkeys, [alice, bob, carol]);
        expect(followRepo.hasPendingContactListChange, isTrue);
        await followRepo.dispose();

        // Case 2: withheld unfollow on top of null-provenance record.
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice],
            broadcastPending: true,
            pendingRemoved: [bob],
          ).encode(),
        });
        getCachedEventsByKind = (kind) =>
            kind == EventKind.contactList ? [personalEvent] : [];

        final unfollowRepo = buildRepository(isOnline: () => false);
        addTearDown(unfollowRepo.dispose);
        await unfollowRepo.initialize();

        expect(unfollowRepo.followingPubkeys, [alice]);
        expect(unfollowRepo.hasPendingContactListChange, isTrue);
      },
    );

    test(
      'republishContactList persists cleared broadcast_pending and updated '
      'provenance after publishing a withheld edit',
      () async {
        final initial = contactList(createdAt: 1000, follows: [alice, bob]);
        SharedPreferences.setMockInitialValues({
          FollowingCacheRecord.storageKey(owner): FollowingCacheRecord(
            pubkeys: [alice],
            createdAt: initial.createdAt,
            eventId: initial.id,
            broadcastPending: true,
            pendingRemoved: [bob],
          ).encode(),
        });

        var online = false;
        final repository = buildRepository(isOnline: () => online);
        addTearDown(repository.dispose);
        await repository.initialize();
        expect(repository.hasPendingContactListChange, isTrue);

        online = true;
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async =>
              (events: <Event>[initial], timedOut: false, noRelays: false),
        );
        final publishedEvent = contactList(createdAt: 2000, follows: [alice]);
        when(
          () => mockNostrClient.sendContactList(
            any(),
            any(),
            tempRelays: any(named: 'tempRelays'),
            targetRelays: any(named: 'targetRelays'),
          ),
        ).thenAnswer((_) async => publishedEvent);

        await repository.republishContactList();

        expect(repository.hasPendingContactListChange, isFalse);
        final prefs = await SharedPreferences.getInstance();
        final saved = FollowingCacheRecord.decode(
          prefs.getString(FollowingCacheRecord.storageKey(owner))!,
        );
        expect(saved.broadcastPending, isFalse);
        expect(saved.pendingAdded, isEmpty);
        expect(saved.pendingRemoved, isEmpty);
        expect(saved.createdAt, publishedEvent.createdAt);
        expect(saved.eventId, publishedEvent.id);
        expect(saved.pubkeys, [alice]);
      },
    );

    test(
      'republish persists the newer list read while the send was in flight',
      () async {
        final initial = contactList(createdAt: 1000, follows: [alice]);
        final key = FollowingCacheRecord.storageKey(owner);
        SharedPreferences.setMockInitialValues({
          key: FollowingCacheRecord(
            pubkeys: [alice],
            createdAt: initial.createdAt,
            eventId: initial.id,
          ).encode(),
        });
        final repository = buildRepository();
        addTearDown(repository.dispose);
        await repository.initialize();
        final sending = Completer<void>();
        final response = Completer<Event>();
        when(() => mockNostrClient.sendContactList(any(), any())).thenAnswer(
          (_) {
            sending.complete();
            return response.future;
          },
        );
        final republish = repository.republishContactList();
        await sending.future;

        final newer = contactList(createdAt: 3000, follows: [alice, carol]);
        when(
          () => mockNostrClient.queryEventsDetailed(
            any(),
            requireAllRelaysSettled: true,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => (events: [newer], timedOut: false, noRelays: false),
        );
        await repository.refreshFollowingForFeed();
        response.complete(contactList(createdAt: 2000, follows: [alice]));
        await republish;

        final prefs = await SharedPreferences.getInstance();
        final saved = FollowingCacheRecord.decode(prefs.getString(key)!);
        expect(saved.eventId, newer.id);
        expect(saved.pubkeys, [alice, carol]);
      },
    );
  });
}
