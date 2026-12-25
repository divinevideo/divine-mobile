// ABOUTME: Tests for FollowRepository's CacheSync-backed watcher methods
// ABOUTME: Covers cache emission, live emission, count derivation, forceRefresh

import 'dart:async';
import 'dart:math';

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
    // Self-registered so the stub below works in every file that builds this
    // mock, whether or not that file has its own `setUpAll`. Idempotent.
    registerFallbackValue(Duration.zero);
    // The pre-broadcast read of our own kind 3 goes through
    // `queryEventsDetailed` so it can tell a relay's "I hold nothing" apart
    // from an answer nobody gave (#8265). Default to a *settled* empty answer
    // — the relay replied and holds nothing — which is the state every test
    // here was written in, and which still broadcasts. Tests about the
    // inconclusive read override this with `timedOut` or `noRelays`.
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

class _RecordingCacheDao extends FakeCacheDao {
  Duration? lastTtl;

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {
    lastTtl = ttl;
    await super.write(key: key, payload: payload, ttl: ttl);
  }
}

/// Subclass that overrides the data-source methods wrapped by the cached
/// watchers, so tests can drive deterministic input without standing up a
/// full Nostr stack.
class _TestableFollowRepository extends FollowRepository {
  _TestableFollowRepository({
    required super.nostrClient,
    required this.othersFollowersResult,
    required this.othersFollowingResult,
    this.myFollowersResult = const [],
    this.myFollowerCountResult = 0,
    this.othersFollowerCountResult = 0,
    Stream<FollowersSnapshot>? myFollowersStream,
  }) : _myFollowersStream = myFollowersStream,
       super(indexerRelayUrls: const []);

  final List<String> myFollowersResult;
  final int myFollowerCountResult;
  final int othersFollowerCountResult;
  // Injected only in regression tests that need to simulate the two-phase
  // emission pattern of the production watchMyFollowers() method.
  final Stream<FollowersSnapshot>? _myFollowersStream;
  final List<String> othersFollowersResult;
  final FollowingSnapshot othersFollowingResult;

  int getFollowersCallCount = 0;
  int getMyFollowersCallCount = 0;
  int getOthersFollowingCallCount = 0;

  @override
  Future<List<String>> getMyFollowers() async {
    getMyFollowersCallCount++;
    return myFollowersResult;
  }

  @override
  Future<int> getMyFollowerCount() async => myFollowerCountResult;

  // The cached watchers fetch a whole snapshot rather than a pubkey list, so
  // the list overrides above are routed through here to keep feeding them.
  @override
  Stream<FollowersSnapshot> watchMyFollowersSnapshots() async* {
    final pubkeys = await getMyFollowers();
    final countFromService = await getMyFollowerCount();
    yield FollowersSnapshot(
      pubkeys: pubkeys,
      count: max(pubkeys.length, countFromService),
    );
  }

  @override
  Stream<FollowersSnapshot> watchFollowersSnapshots(String pubkey) async* {
    final pubkeys = await getFollowers(pubkey);
    final countFromService = await getFollowerCount(pubkey);
    yield FollowersSnapshot(
      pubkeys: pubkeys,
      count: max(pubkeys.length, countFromService),
    );
  }

  @override
  Stream<FollowersSnapshot> watchMyFollowers() {
    // When a custom stream is injected (regression tests), use it; otherwise
    // fall back to a single-value stream derived from myFollowersResult.
    return _myFollowersStream ??
        Stream.value(
          FollowersSnapshot(
            pubkeys: myFollowersResult,
            count: myFollowerCountResult,
          ),
        );
  }

  @override
  Future<List<String>> getFollowers(String pubkey) async {
    getFollowersCallCount++;
    return othersFollowersResult;
  }

  @override
  Future<int> getFollowerCount(String pubkey) async =>
      othersFollowerCountResult;

  @override
  Future<FollowingSnapshot> getOthersFollowing(String pubkey) async {
    getOthersFollowingCallCount++;
    return othersFollowingResult;
  }
}

void main() {
  late _RecordingCacheDao dao;
  late _MockNostrClient mockNostrClient;

  setUp(() async {
    dao = _RecordingCacheDao();
    await CacheSync.init(dao: dao);
    mockNostrClient = _MockNostrClient();
    when(() => mockNostrClient.publicKey).thenReturn('current-user');
    // Resolves what the cache holds, as the client does once it is filled.
    when(() => mockNostrClient.resolvePublicKey()).thenAnswer((_) async {
      final key = mockNostrClient.publicKey;
      return key.isEmpty ? null : key;
    });
    when(() => mockNostrClient.hasKeys).thenReturn(true);
    SharedPreferences.setMockInitialValues({});
  });

  group('FollowRepository.watchMyFollowersCached', () {
    test('writes the cache with the profile-list TTL', () async {
      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        myFollowersResult: const ['a'],
        myFollowerCountResult: 1,
        othersFollowersResult: const [],
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      await repo.watchMyFollowersCached().drain<void>();

      expect(dao.lastTtl, const Duration(seconds: 30));
    });

    test('emits live result when cache is empty', () async {
      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        myFollowersResult: const ['a', 'b'],
        myFollowerCountResult: 2,
        othersFollowersResult: const [],
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      final events = await repo.watchMyFollowersCached().take(1).toList();

      expect(events, hasLength(1));
      expect(events[0].isLive, isTrue);
      expect(events[0].data.pubkeys, ['a', 'b']);
      expect(events[0].data.count, 2);
    });

    test('emits cached then live when cache is populated', () async {
      await dao.write(
        key: 'current-user:my_followers',
        payload: const FollowersSnapshot(
          pubkeys: ['cached'],
          count: 1,
        ).toJson(),
      );

      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        myFollowersResult: const ['live'],
        myFollowerCountResult: 1,
        othersFollowersResult: const [],
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      final events = await repo.watchMyFollowersCached().take(2).toList();

      expect(events, hasLength(2));
      expect(events[0].isLive, isFalse);
      expect(events[0].data.pubkeys, ['cached']);
      expect(events[1].isLive, isTrue);
      expect(events[1].data.pubkeys, ['live']);
    });

    test('uses current-user scoped cache key', () async {
      await dao.write(
        key: 'alice:my_followers',
        payload: const FollowersSnapshot(
          pubkeys: ['alice_cached'],
          count: 1,
        ).toJson(),
      );
      when(() => mockNostrClient.publicKey).thenReturn('bob');

      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        myFollowersResult: const ['bob_live'],
        myFollowerCountResult: 1,
        othersFollowersResult: const [],
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      final events = await repo.watchMyFollowersCached().take(1).toList();

      expect(events, hasLength(1));
      expect(events[0].isLive, isTrue);
      expect(events[0].data.pubkeys, ['bob_live']);
    });

    test(
      'regression – disk cache and in-memory followers cache both populated: '
      'emits exactly [cached, live] with network data, not the in-memory '
      'snapshot',
      () async {
        await dao.write(
          key: 'current-user:my_followers',
          payload: const FollowersSnapshot(
            pubkeys: ['disk'],
            count: 1,
          ).toJson(),
        );

        // _myFollowersStream emits two values, replicating the two-phase
        // emission pattern that watchMyFollowers() uses when
        // _hasMyFollowersCache is true: first the in-memory snapshot, then
        // the live network data.
        //
        // Regression: the old CacheSync.watchStream-based implementation
        // tagged the first (in-memory) emission as CacheResult.live, so
        // take(2) returned [cached(disk), live(in_memory)] and
        // events[1].data.pubkeys equalled ['in_memory'] instead of
        // ['network']. This test would have failed against the old code.
        //
        // With the fix (CacheSync.watchOne), watchMyFollowers() is not called
        // at all; getMyFollowers()/getMyFollowerCount() drive the single live
        // fetch and produce exactly [cached(disk), live(network)].
        final repo = _TestableFollowRepository(
          nostrClient: mockNostrClient,
          myFollowersResult: const ['network'],
          myFollowerCountResult: 1,
          myFollowersStream: Stream.fromIterable([
            const FollowersSnapshot(pubkeys: ['in_memory'], count: 1),
            const FollowersSnapshot(pubkeys: ['network'], count: 1),
          ]),
          othersFollowersResult: const [],
          othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
        );

        final events = await repo.watchMyFollowersCached().take(2).toList();

        expect(events, hasLength(2));
        expect(events[0].isLive, isFalse);
        expect(events[0].data.pubkeys, ['disk']);
        expect(events[1].isLive, isTrue);
        // Must be ['network'] from getMyFollowers(), NOT ['in_memory'] from
        // the watchMyFollowers() in-memory cache phase.
        expect(events[1].data.pubkeys, ['network']);
        expect(repo.getMyFollowersCallCount, 1);
      },
    );
  });

  group('FollowRepository.watchMyFollowingCached', () {
    final owner = 'c' * 64;
    final local = 'a' * 64;
    final selected = 'b' * 64;

    FollowRepository createRepository() {
      final repository = FollowRepository(
        nostrClient: mockNostrClient,
        indexerRelayUrls: const [],
      );
      addTearDown(repository.dispose);
      return repository;
    }

    void stubRefresh({
      Completer<void>? gate,
      List<String> pubkeys = const [],
      bool timedOut = false,
    }) {
      when(
        () => mockNostrClient.readEvents(
          any(),
          useCache: false,
          requireAllRelaysSettled: true,
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer((_) async {
        final queryOwner = mockNostrClient.publicKey;
        await gate?.future;
        return QueryResult(
          events: [
            if (pubkeys.isNotEmpty)
              Event(
                queryOwner,
                EventKind.contactList,
                [
                  for (final pubkey in pubkeys) ['p', pubkey],
                ],
                '',
                createdAt: 2000,
              ),
          ],
          endedBy: timedOut ? QueryEnd.deadline : QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        );
      });
    }

    setUp(() {
      when(() => mockNostrClient.publicKey).thenReturn(owner);
      stubRefresh();
    });

    test('writes the cache with the profile-list TTL', () async {
      final repo = createRepository();

      await repo.watchMyFollowingCached().drain<void>();

      expect(dao.lastTtl, const Duration(seconds: 30));
    });

    test(
      'refreshes repository state instead of querying another user list',
      () async {
        final repo = createRepository();
        stubRefresh(pubkeys: [selected]);

        final result = await repo.watchMyFollowingCached().single;

        expect(result.isLive, isTrue);
        expect(result.data.pubkeys, [selected]);
        expect(repo.followingPubkeys, [selected]);
        verify(
          () => mockNostrClient.readEvents(
            any(),
            useCache: false,
            requireAllRelaysSettled: true,
            timeout: any(named: 'timeout'),
          ),
        ).called(1);
        verifyNever(() => mockNostrClient.queryEvents(any()));
      },
    );

    test('cache replay uses repository membership and remains stale', () async {
      SharedPreferences.setMockInitialValues({
        'following_list_$owner': '["$local"]',
      });
      when(
        () => mockNostrClient.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
        ),
      ).thenAnswer((_) => const Stream<Event>.empty());
      when(() => mockNostrClient.unsubscribe(any())).thenAnswer((_) async {});
      final repo = createRepository();
      await repo.initialize();
      await dao.write(
        key: '$owner:my_following',
        payload: const FollowingSnapshot(pubkeys: ['disk'], count: 1).toJson(),
      );
      final refreshGate = Completer<void>();
      stubRefresh(gate: refreshGate, pubkeys: [selected]);

      final iterator = StreamIterator(repo.watchMyFollowingCached());
      addTearDown(iterator.cancel);
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current.isLive, isFalse);
      expect(iterator.current.data.pubkeys, [local]);
      refreshGate.complete();
      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current.isLive, isTrue);
      expect(iterator.current.data.pubkeys, [selected]);
      expect(await iterator.moveNext(), isFalse);
    });

    test('does not replay an empty list before membership is known', () async {
      await dao.write(
        key: '$owner:my_following',
        payload: const FollowingSnapshot(pubkeys: ['disk'], count: 1).toJson(),
      );
      final refreshGate = Completer<void>();
      final repo = createRepository();
      stubRefresh(gate: refreshGate);
      final events = <CacheResult<FollowingSnapshot>>[];
      final subscription = repo.watchMyFollowingCached().listen(events.add);
      addTearDown(subscription.cancel);

      await pumpEventQueue();
      expect(events, isEmpty);

      refreshGate.complete();
      await pumpEventQueue();
      expect(events.single.isLive, isTrue);
      expect(events.single.data.pubkeys, isEmpty);
    });

    test(
      'partial refresh keeps a disk snapshot before membership is known',
      () async {
        final cached = FollowingSnapshot(pubkeys: [local], count: 1);
        await dao.write(key: '$owner:my_following', payload: cached.toJson());
        final repo = createRepository();
        stubRefresh(pubkeys: [selected], timedOut: true);

        final result = await repo.watchMyFollowingCached().single;

        expect(result.isStale, isTrue);
        expect(result.data.pubkeys, [local]);
        expect(repo.followingPubkeys, isEmpty);
        expect(dao.rawRead('$owner:my_following'), cached.toJson());
      },
    );

    test(
      'inconclusive refresh is stale and does not write the cache',
      () async {
        final repo = createRepository();
        stubRefresh(pubkeys: [selected], timedOut: true);

        final result = await repo.watchMyFollowingCached().single;

        expect(result.isLive, isFalse);
        expect(result.data.pubkeys, isEmpty);
        expect(dao.rawRead('$owner:my_following'), isNull);
      },
    );

    for (final dispose in [false, true]) {
      test(
        'drops a late refresh after ${dispose ? 'disposal' : 'account change'}',
        () async {
          final gate = Completer<void>();
          final repo = createRepository();
          stubRefresh(gate: gate, pubkeys: [selected]);

          final results = repo.watchMyFollowingCached().toList();
          await pumpEventQueue();
          verify(
            () => mockNostrClient.readEvents(
              any(),
              useCache: false,
              requireAllRelaysSettled: true,
              timeout: any(named: 'timeout'),
            ),
          ).called(1);
          if (dispose) {
            await repo.dispose();
          } else {
            when(() => mockNostrClient.publicKey).thenReturn('d' * 64);
          }
          gate.complete();

          expect(await results, isEmpty);
          expect(repo.followingPubkeys, isEmpty);
          expect(dao.rawRead('$owner:my_following'), isNull);
        },
      );
    }

    test('uses current-user scoped cache key', () async {
      final other = 'd' * 64;
      when(() => mockNostrClient.publicKey).thenReturn(other);
      final repo = createRepository();

      await repo.watchMyFollowingCached().drain<void>();

      expect(dao.rawRead('$other:my_following'), isNotNull);
      expect(dao.rawRead('$owner:my_following'), isNull);
    });
  });

  group('FollowRepository.watchOthersFollowersCached', () {
    test('uses max of follower list length and authoritative count', () async {
      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        othersFollowersResult: const ['p1', 'p2', 'p3'],
        othersFollowerCountResult: 10,
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      final events = await repo
          .watchOthersFollowersCached('target')
          .take(1)
          .toList();

      expect(events, hasLength(1));
      expect(events[0].data.pubkeys, ['p1', 'p2', 'p3']);
      expect(events[0].data.count, 10);
    });

    test('expired cached entry is served stale, then refreshed live', () async {
      var clock = DateTime.utc(2026, 10, 14);
      dao.now = () => clock;
      await dao.write(
        key: 'target:others_followers',
        payload: const FollowersSnapshot(pubkeys: ['stale'], count: 1).toJson(),
        ttl: const Duration(hours: 1),
      );
      clock = clock.add(const Duration(hours: 2));

      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        othersFollowersResult: const ['fresh'],
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      final events = await repo
          .watchOthersFollowersCached('target')
          .take(2)
          .toList();

      expect(events, hasLength(2));
      expect(events[0].isLive, isFalse);
      expect(events[0].data.pubkeys, ['stale']);
      expect(events[1].isLive, isTrue);
      expect(events[1].data.pubkeys, ['fresh']);
    });

    test('uses cacheFirst policy for fresh cached profile lists', () async {
      await dao.write(
        key: 'target:others_followers',
        payload: const FollowersSnapshot(pubkeys: ['stale'], count: 1).toJson(),
        ttl: const Duration(hours: 1),
      );

      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        othersFollowersResult: const ['fresh'],
        othersFollowerCountResult: 5,
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      final events = await repo
          .watchOthersFollowersCached('target')
          .take(1)
          .toList();

      expect(events, hasLength(1));
      expect(events[0].isLive, isFalse);
      expect(events[0].data.pubkeys, ['stale']);
      expect(repo.getFollowersCallCount, 0);
    });

    test('forceRefresh skips cached emission', () async {
      await dao.write(
        key: 'target:others_followers',
        payload: const FollowersSnapshot(pubkeys: ['stale'], count: 1).toJson(),
      );

      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        othersFollowersResult: const ['fresh'],
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      final events = await repo
          .watchOthersFollowersCached('target', forceRefresh: true)
          .take(1)
          .toList();

      expect(events, hasLength(1));
      expect(events[0].isLive, isTrue);
      expect(events[0].data.pubkeys, ['fresh']);
    });

    test('uses pubkey-scoped cache key', () async {
      await dao.write(
        key: 'alice:others_followers',
        payload: const FollowersSnapshot(
          pubkeys: ['alice_cached'],
          count: 1,
        ).toJson(),
      );

      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        othersFollowersResult: const ['bob_live'],
        othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
      );

      // Querying 'bob' must NOT see 'alice's cache.
      final events = await repo
          .watchOthersFollowersCached('bob')
          .take(1)
          .toList();

      expect(events, hasLength(1));
      expect(events[0].isLive, isTrue);
      expect(events[0].data.pubkeys, ['bob_live']);
    });
  });

  group('FollowRepository.watchOthersFollowingCached', () {
    test('emits live FollowingSnapshot from getOthersFollowing', () async {
      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        othersFollowersResult: const [],
        othersFollowingResult: const FollowingSnapshot(
          pubkeys: ['f1', 'f2'],
          count: 2,
        ),
      );

      final events = await repo
          .watchOthersFollowingCached('target')
          .take(1)
          .toList();

      expect(events, hasLength(1));
      expect(events[0].isLive, isTrue);
      expect(events[0].data.pubkeys, ['f1', 'f2']);
      expect(events[0].data.count, 2);
    });

    test('uses cacheFirst policy for fresh cached following lists', () async {
      await dao.write(
        key: 'target:others_following',
        payload: const FollowingSnapshot(pubkeys: ['stale'], count: 1).toJson(),
        ttl: const Duration(hours: 1),
      );

      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        othersFollowersResult: const [],
        othersFollowingResult: const FollowingSnapshot(
          pubkeys: ['fresh'],
          count: 1,
        ),
      );

      final events = await repo
          .watchOthersFollowingCached('target')
          .take(1)
          .toList();

      expect(events, hasLength(1));
      expect(events[0].isLive, isFalse);
      expect(events[0].data.pubkeys, ['stale']);
      expect(repo.getOthersFollowingCallCount, 0);
    });

    test('forceRefresh skips cached emission', () async {
      await dao.write(
        key: 'target:others_following',
        payload: const FollowingSnapshot(pubkeys: ['stale'], count: 1).toJson(),
      );

      final repo = _TestableFollowRepository(
        nostrClient: mockNostrClient,
        othersFollowersResult: const [],
        othersFollowingResult: const FollowingSnapshot(
          pubkeys: ['fresh'],
          count: 1,
        ),
      );

      final events = await repo
          .watchOthersFollowingCached('target', forceRefresh: true)
          .take(1)
          .toList();

      expect(events, hasLength(1));
      expect(events[0].isLive, isTrue);
      expect(events[0].data.pubkeys, ['fresh']);
    });
  });

  group('cache key shape guardrail (#4382 re-orphan prevention)', () {
    // follow_repository was the sole cache_sync key-writer that ever used the
    // orphan-prone legacy `operation_${pubkey}` underscore shape (between #4251
    // and #4361, before RFC #4244's `${pubkey}:operation` colon shape landed).
    // Those keys did not start with the pubkey, so invalidatePrefix(pubkey)
    // never reached them, and with no TTL they were never re-read. These tests
    // fail loudly if any key builder ever re-emits one of those legacy
    // prefixes, which would silently re-introduce that orphan-prone shape.
    //
    // All four current builders are covered — my_followers_, my_following_,
    // others_followers_, others_following_ — so the guard has no 2-of-4 blind
    // spot.
    void expectNoLegacyPrefixedKey() {
      const legacyPrefixes = [
        'my_followers_',
        'my_following_',
        'others_followers_',
        'others_following_',
      ];
      expect(
        dao.keys.every(
          (k) => legacyPrefixes.every((prefix) => !k.startsWith(prefix)),
        ),
        isTrue,
        reason:
            'follow_repository cache keys must use the RFC #4244 '
            'pubkey-prefixed "pubkey:operation" shape, never the legacy '
            '"operation_pubkey" shape (#4382).',
      );
    }

    test(
      'watchMyFollowersCached writes a colon-scoped key, not legacy',
      () async {
        final repo = _TestableFollowRepository(
          nostrClient: mockNostrClient,
          myFollowersResult: const ['a'],
          myFollowerCountResult: 1,
          othersFollowersResult: const [],
          othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
        );

        await repo.watchMyFollowersCached().take(1).toList();

        expect(dao.rawRead('current-user:my_followers'), isNotNull);
        expect(dao.keys, isNotEmpty);
        expectNoLegacyPrefixedKey();
      },
    );

    test(
      'watchMyFollowingCached writes a colon-scoped key, not legacy',
      () async {
        final repo = _TestableFollowRepository(
          nostrClient: mockNostrClient,
          othersFollowersResult: const [],
          othersFollowingResult: const FollowingSnapshot(
            pubkeys: ['a'],
            count: 1,
          ),
        );

        when(
          () => mockNostrClient.readEvents(
            any(),
            useCache: false,
            requireAllRelaysSettled: true,
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (_) async => const QueryResult(
            events: [],
            endedBy: QueryEnd.complete,
            answeredNetworkRelayCount: 1,
          ),
        );
        await repo.watchMyFollowingCached().drain<void>();

        expect(dao.rawRead('current-user:my_following'), isNotNull);
        expect(dao.keys, isNotEmpty);
        expectNoLegacyPrefixedKey();
      },
    );

    test(
      'watchOthersFollowersCached writes a colon-scoped key, not legacy',
      () async {
        final repo = _TestableFollowRepository(
          nostrClient: mockNostrClient,
          othersFollowersResult: const ['a'],
          othersFollowerCountResult: 1,
          othersFollowingResult: const FollowingSnapshot(pubkeys: [], count: 0),
        );

        await repo.watchOthersFollowersCached('target').take(1).toList();

        expect(dao.rawRead('target:others_followers'), isNotNull);
        expect(dao.keys, isNotEmpty);
        expectNoLegacyPrefixedKey();
      },
    );

    test(
      'watchOthersFollowingCached writes a colon-scoped key, not legacy',
      () async {
        final repo = _TestableFollowRepository(
          nostrClient: mockNostrClient,
          othersFollowersResult: const [],
          othersFollowingResult: const FollowingSnapshot(
            pubkeys: ['a'],
            count: 1,
          ),
        );

        await repo.watchOthersFollowingCached('target').take(1).toList();

        expect(dao.rawRead('target:others_following'), isNotNull);
        expect(dao.keys, isNotEmpty);
        expectNoLegacyPrefixedKey();
      },
    );
  });
}
